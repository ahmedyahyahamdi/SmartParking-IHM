import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_parking/l10n/app_localizations.dart';
import 'package:smart_parking/models/geo_point.dart';
import 'package:smart_parking/models/reservation.dart';
import 'package:smart_parking/providers/app_state.dart';
import 'package:smart_parking/repositories/reservation_repository.dart';
import 'package:smart_parking/screens/bookings/bookings_screen.dart';
import 'package:smart_parking/screens/navigation/navigation_screen.dart';
import 'package:smart_parking/services/database_service.dart';
import 'package:smart_parking/services/gps_location_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'test_database.dart';

class FakeGps implements GpsLocationSource {
  final controller = StreamController<GpsLocationEvent>.broadcast(sync: true);
  @override
  Stream<GpsLocationEvent> get events => controller.stream;
  void position(GeoPoint point) => controller.add(
    GpsLocationEvent.position(
      GpsPositionData(
        point: point,
        accuracyMeters: 3,
        speedMetersPerSecond: 0,
        timestamp: DateTime.now(),
      ),
    ),
  );
  @override
  Future<void> start() async {}
  @override
  Future<void> stop() async {}
  @override
  Future<void> close() => controller.close();
}

void main() {
  test(
    'confirmed persists, GPS gates parking, and parked keeps its reservation',
    () async {
      final gps = FakeGps();
      final fixture = await createTestFixture(gpsLocationSource: gps);
      addTearDown(fixture.dispose);
      final state = fixture.state;
      await state.updateProfile(
        state.profile.copyWith(accessibilityNeeds: false),
      );
      final parking = state.parkings.first;
      final arrival = DateTime.now().add(const Duration(hours: 1));
      final reservation = await state.confirmReservation(
        parking: parking,
        arrival: arrival,
        durationHours: 2,
      );
      expect(reservation.status, ReservationStatus.confirmed);
      await expectLater(state.markParked(reservation.id), throwsStateError);
      await state.setGpsEnabled(true);
      gps.position(const GeoPoint(48.8566, 2.3522));
      await expectLater(state.markParked(reservation.id), throwsStateError);
      final reopened = await fixture.createAdditionalState();
      addTearDown(() async {
        await reopened.closeBatteryMonitoring();
        await reopened.closeLocation();
      });
      expect(reopened.reservations.single.status, ReservationStatus.confirmed);
      gps.position(GeoPoint(parking.latitude, parking.longitude));
      expect(state.reservations.single.status, ReservationStatus.confirmed);
      await state.markParked(reservation.id);
      expect(state.reservations.single.status, ReservationStatus.parked);
      final rows = await fixture.reservationRepository.getForUser(
        state.profile.id,
      );
      expect(rows.single.status, ReservationStatus.parked);
      await expectLater(state.markParked(reservation.id), throwsStateError);
      await expectLater(
        fixture.reservationRepository.create(
          profile: state.profile,
          parking: parking,
          arrival: arrival,
          durationMinutes: 60,
          preferredSpotId: reservation.spotId,
        ),
        throwsStateError,
      );
      await state.cancelReservation(reservation.id);
      expect(state.reservations.single.status, ReservationStatus.parked);
    },
  );

  test('cancelled reservation cannot become parked', () async {
    final gps = FakeGps();
    final fixture = await createTestFixture(gpsLocationSource: gps);
    addTearDown(fixture.dispose);
    final state = fixture.state;
    await state.updateProfile(
      state.profile.copyWith(accessibilityNeeds: false),
    );
    final parking = state.parkings.first;
    final reservation = await state.confirmReservation(
      parking: parking,
      arrival: DateTime.now().add(const Duration(hours: 1)),
      durationHours: 1,
    );
    await state.cancelReservation(reservation.id);
    await state.setGpsEnabled(true);
    gps.position(GeoPoint(parking.latitude, parking.longitude));
    await expectLater(state.markParked(reservation.id), throwsStateError);
    expect(state.reservations.single.status, ReservationStatus.cancelled);
  });

  testWidgets(
    'confirmed history can resume navigation without a premature parking button',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      final gps = FakeGps();
      final fixture = await createTestFixture(gpsLocationSource: gps);
      addTearDown(fixture.dispose);
      final state = fixture.state;
      await state.updateProfile(
        state.profile.copyWith(accessibilityNeeds: false),
      );
      final parking = state.parkings.first;
      final reservation = await state.confirmReservation(
        parking: parking,
        arrival: DateTime.now().add(const Duration(hours: 1)),
        durationHours: 1,
      );
      await state.setGpsEnabled(true);
      gps.position(const GeoPoint(48.8566, 2.3522));
      await tester.pumpWidget(
        AppScope(
          notifier: state,
          child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: BookingsScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Confirmed'), findsOneWidget);
      expect(find.text('Not parked'), findsOneWidget);
      await tester.tap(find.text(parking.name));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationScreen), findsOneWidget);
      expect(find.text("I've parked my car"), findsNothing);
      expect(find.byKey(const Key('arrivedButton')), findsNothing);
      Navigator.of(tester.element(find.byType(NavigationScreen))).pop();
      await tester.pumpAndSettle();
      expect(state.reservations.single.status, ReservationStatus.confirmed);
      expect(find.text('Not parked'), findsOneWidget);
      await tester.tap(find.text(parking.name));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationScreen), findsOneWidget);
      expect(find.text("I've parked my car"), findsNothing);
      expect(
        (await fixture.reservationRepository.getForUser(
          state.profile.id,
        )).single.id,
        reservation.id,
      );
    },
  );

  test('v6 migration preserves historical and confirmed reservations', () async {
    sqfliteFfiInit();
    final folder = await Directory.systemTemp.createTemp('reservation_v7_');
    final path = '${folder.path}/db.sqlite';
    final old = DatabaseService(
      factory: databaseFactoryFfiNoIsolate,
      databasePath: path,
    );
    final db = await old.database;
    await db.execute('DROP TABLE reservations');
    await db.execute(
      "CREATE TABLE reservations (id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER NOT NULL, spot_id INTEGER NOT NULL, arrival_time INTEGER NOT NULL, duration_minutes INTEGER NOT NULL, total_price REAL NOT NULL, status TEXT NOT NULL CHECK(status IN ('confirmed','cancelled','completed')), created_at INTEGER NOT NULL, FOREIGN KEY(user_id) REFERENCES user_profiles(id), FOREIGN KEY(spot_id) REFERENCES parking_spots(id))",
    );
    final spots = await db.query('parking_spots', columns: ['id'], limit: 3);
    for (var i = 0; i < 3; i++) {
      await db.insert('reservations', {
        'user_id': 1,
        'spot_id': spots[i]['id'],
        'arrival_time': 1900000000000,
        'duration_minutes': 60,
        'total_price': 1,
        'status': ['confirmed', 'completed', 'cancelled'][i],
        'created_at': i,
      });
    }
    await db.execute('PRAGMA user_version = 6');
    await old.close();
    final upgraded = DatabaseService(
      factory: databaseFactoryFfiNoIsolate,
      databasePath: path,
    );
    addTearDown(() async {
      await upgraded.close();
      if (await folder.exists()) await folder.delete(recursive: true);
    });
    final migrated = await upgraded.database;
    final rows = await migrated.query('reservations', orderBy: 'id');
    expect(rows.map((row) => row['status']), [
      'confirmed',
      'parked',
      'cancelled',
    ]);
    expect(await migrated.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    await upgraded.close();
    final reservations = await ReservationRepository(upgraded).getForUser(1);
    expect(
      reservations.map((item) => item.status),
      containsAll([
        ReservationStatus.confirmed,
        ReservationStatus.parked,
        ReservationStatus.cancelled,
      ]),
    );
  });
}
