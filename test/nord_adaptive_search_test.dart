import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_parking/l10n/app_localizations.dart';
import 'package:smart_parking/models/geo_point.dart';
import 'package:smart_parking/models/parking_search.dart';
import 'package:smart_parking/models/user_profile.dart';
import 'package:smart_parking/providers/app_state.dart';
import 'package:smart_parking/screens/search/available_parking_screen.dart';
import 'package:smart_parking/services/distance_service.dart';
import 'package:smart_parking/services/simulated_location_service.dart';

import 'test_database.dart';

void main() {
  const nord = GeoPoint(36.839500, 10.197500);
  final arrival = DateTime(2030, 1, 25, 10);

  test(
    'destination and actual parking equipment satisfy each radius',
    () async {
      final fixture = await createTestFixture();
      addTearDown(fixture.dispose);
      final destination = const SimulatedLocationService().resolveDestination(
        '  CENTRE   URBAIN NORD ',
      )!;
      expect(destination.latitude, nord.latitude);
      expect(destination.longitude, nord.longitude);
      final parkings = await fixture.parkingRepository.getActiveParkings(
        arrival: arrival,
        durationMinutes: 180,
      );
      final first = <int>[];
      final middle = <int>[];
      final outerCombined = <int>[];
      for (final parking in parkings) {
        final distance = DistanceService().distanceMetersBetween(
          nord,
          GeoPoint(parking.latitude, parking.longitude),
        );
        if (distance > 2000) continue;
        final spots = await fixture.parkingRepository.getAvailableSpots(
          parkingId: parking.id,
          arrival: arrival,
          durationMinutes: 180,
          vehicleType: VehicleType.car,
        );
        final ev = spots.any((spot) => spot.hasEvCharging);
        final pmr = spots.any((spot) => spot.isPmr);
        final both = spots.any((spot) => spot.isPmr && spot.hasEvCharging);
        if (distance <= 500) {
          expect(ev || pmr, isFalse, reason: parking.name);
          expect(spots, isNotEmpty);
          first.add(parking.id);
        } else if (distance <= 1000) {
          expect(ev != pmr, isTrue, reason: parking.name);
          expect(both, isFalse, reason: parking.name);
          middle.add(parking.id);
        } else if (both) {
          outerCombined.add(parking.id);
        }
      }
      expect(first, containsAll([24, 25]));
      expect(middle, containsAll([7, 26, 27]));
      expect(outerCombined, containsAll([28, 29]));
    },
  );

  test('AND search expands from 500 m to 2 km, independent of GPS', () async {
    final fixture = await createTestFixture();
    addTearDown(fixture.dispose);
    final state = fixture.state;
    await state.updateProfile(
      state.profile.copyWith(
        accessibilityNeeds: true,
        evPreference: EvPreference.always,
        maxWalkingDistanceMeters: 500,
      ),
    );
    List<int>? expected;
    for (final point in [
      const GeoPoint(48.8566, 2.3522),
      nord,
      const GeoPoint(36.795244, 10.180582),
    ]) {
      await state.searchDestination(
        'Centre Urbain Nord',
        currentPosition: point,
      );
      expect(state.lastSearchResult!.status, ParkingSearchStatus.noEvAvailable);
      expect(state.parkings, isEmpty);
      expect(state.lastSearchResult!.possibleExpansionRadii.first, 1000);
      await state.expandSearch(1000);
      expect(
        state.lastSearchResult!.status,
        ParkingSearchStatus.noCompatibleSpot,
      );
      expect(state.parkings, isEmpty);
      expect(
        state.lastSearchResult!.alternatives.availableWithoutEvConstraint,
        greaterThan(0),
      );
      expect(
        state.lastSearchResult!.alternatives.availableWithoutPmrConstraint,
        greaterThan(0),
      );
      expect(state.lastSearchResult!.possibleExpansionRadii.first, 2000);
      await state.expandSearch(2000);
      expect(state.lastSearchResult!.status, ParkingSearchStatus.success);
      final ids = state.parkings.map((p) => p.id).toList();
      expect(ids, containsAll([28, 29]));
      expect(ids, isNot(contains(7)));
      expect(ids, isNot(contains(26)));
      expect(ids, isNot(contains(27)));
      if (expected != null) expect(ids, expected);
      expected = ids;
      for (final parking in state.parkings) {
        final spots = await fixture.parkingRepository.getAvailableSpots(
          parkingId: parking.id,
          arrival: arrival,
          durationMinutes: 1,
          vehicleType: VehicleType.car,
        );
        expect(spots.any((spot) => spot.isPmr && spot.hasEvCharging), isTrue);
      }
    }
  });

  test('separate PMR and EV spots in one parking do not satisfy AND', () async {
    final fixture = await createTestFixture();
    addTearDown(fixture.dispose);
    final db = await fixture.databaseService.database;
    final spots = await db.query(
      'parking_spots',
      where: "parking_id = ? AND status = 'available' AND vehicle_type = 'car'",
      whereArgs: [24],
      limit: 2,
    );
    final pmr = spots.first['id'];
    final ev = spots.last['id'];
    await db.update(
      'parking_spots',
      {'is_pmr': 1},
      where: 'id = ?',
      whereArgs: [pmr],
    );
    await db.update(
      'parking_spots',
      {'has_ev_charging': 1},
      where: 'id = ?',
      whereArgs: [ev],
    );
    final state = fixture.state;
    await state.updateProfile(
      state.profile.copyWith(
        accessibilityNeeds: true,
        evPreference: EvPreference.always,
        maxWalkingDistanceMeters: 500,
      ),
    );
    await state.searchDestination('Centre Urbain Nord');
    expect(
      state.lastSearchResult!.status,
      ParkingSearchStatus.noCompatibleSpot,
    );
    expect(state.parkings, isEmpty);
    await db.update(
      'parking_spots',
      {'has_ev_charging': 1},
      where: 'id = ?',
      whereArgs: [pmr],
    );
    await state.searchDestination('Centre Urbain Nord');
    expect(state.parkings.map((p) => p.id), contains(24));
    final reservation = await state.confirmReservation(
      parking: state.parkings.singleWhere((p) => p.id == 24),
      arrival: arrival,
      durationHours: 1,
    );
    expect(reservation.spotId, pmr);
  });

  testWidgets('combined profile can use both existing expansion dialogs', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final fixture = (await tester.runAsync(createTestFixture))!;
    addTearDown(fixture.dispose);
    final state = fixture.state;
    await tester.runAsync(() async {
      await state.updateProfile(
        state.profile.copyWith(
          accessibilityNeeds: true,
          evPreference: EvPreference.always,
          maxWalkingDistanceMeters: 500,
        ),
      );
      await state.searchDestination('Centre Urbain Nord');
    });
    await tester.pumpWidget(
      AppScope(
        notifier: state,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AvailableParkingScreen(standalone: true),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No EV charging available'), findsOneWidget);
    await tester.tap(find.text('Expand search to 1 km'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    expect(find.text('No compatible parking available'), findsOneWidget);
    await tester.tap(find.text('Expand search to 2 km'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    expect(state.lastSearchResult!.status, ParkingSearchStatus.success);
    expect(state.parkings.map((p) => p.id), containsAll([28, 29]));
  });
}
