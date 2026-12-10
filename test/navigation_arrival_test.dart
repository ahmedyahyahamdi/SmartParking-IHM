import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_parking/core/theme/app_theme.dart';
import 'package:smart_parking/l10n/app_localizations.dart';
import 'package:smart_parking/models/geo_point.dart';
import 'package:smart_parking/models/reservation.dart';
import 'package:smart_parking/providers/app_state.dart';
import 'package:smart_parking/screens/navigation/navigation_screen.dart';
import 'package:smart_parking/services/arrival_sound_player.dart';
import 'package:smart_parking/services/gps_location_service.dart';
import 'package:smart_parking/services/routing_service.dart';

import 'test_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'notifies a parking arrival once and completes the navigation session',
    (tester) async {
      tester.view
        ..physicalSize = const Size(900, 1700)
        ..devicePixelRatio = 1;
      addTearDown(() {
        tester.view
          ..resetPhysicalSize()
          ..resetDevicePixelRatio();
      });

      final gps = _FakeGpsLocationSource();
      final fixture = await createTestFixture(gpsLocationSource: gps);
      addTearDown(fixture.dispose);
      final state = fixture.state;
      await state.updateProfile(
        state.profile.copyWith(accessibilityNeeds: false),
      );
      final parking = state.parkings.first;
      final reservation = await state.confirmReservation(
        parking: parking,
        arrival: DateTime(2027, 1, 25, 10),
        durationHours: 3,
      );
      await state.setGpsEnabled(true);
      state.setTab(2);

      final sound = _FakeArrivalSoundPlayer();
      late BuildContext homeContext;
      await tester.pumpWidget(
        AppScope(
          notifier: state,
          child: MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(.8)),
              child: child!,
            ),
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) {
                homeContext = context;
                return const Scaffold(body: Text('Home route'));
              },
            ),
          ),
        ),
      );
      await tester.pump();
      unawaited(
        Navigator.of(homeContext).push(
          MaterialPageRoute<void>(
            builder: (_) => NavigationScreen(
              parking: parking,
              reservation: reservation,
              arrivalSoundPlayer: sound,
              routingService: RoutingService(
                client: MockClient((_) async => http.Response('', 500)),
                retryDelay: Duration.zero,
                minimumRequestInterval: Duration.zero,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      gps.add(
        GpsLocationEvent.position(
          GpsPositionData(
            point: GeoPoint(parking.latitude, parking.longitude),
            accuracyMeters: 3,
            speedMetersPerSecond: 0,
            timestamp: DateTime(2026, 12, 5, 12),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('parkingArrivalDialog')), findsOneWidget);
      expect(find.text("You've reached your destination!"), findsOneWidget);
      expect(
        find.text(
          'You have successfully arrived at your selected parking. '
          'Thank you for using Smart Parking.',
        ),
        findsOneWidget,
      );
      expect(find.text(parking.name), findsOneWidget);
      expect(find.text("I've parked my car"), findsOneWidget);
      expect(sound.playCount, 1);
      expect(state.reservations.single.status, ReservationStatus.confirmed);

      gps.add(
        GpsLocationEvent.position(
          GpsPositionData(
            point: GeoPoint(parking.latitude, parking.longitude),
            accuracyMeters: 3,
            speedMetersPerSecond: 0,
            timestamp: DateTime(2026, 12, 5, 12, 0, 1),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(sound.playCount, 1);

      await tester.tap(find.byKey(const Key('confirmParkingArrivalButton')));
      await tester.pumpAndSettle();

      expect(find.text('To Your Destination'), findsOneWidget);
      expect(
        state.reservations
            .singleWhere((item) => item.id == reservation.id)
            .status,
        ReservationStatus.parked,
      );
      expect(sound.disposed, isFalse);
    },
  );

  testWidgets(
    'shows an inline parking confirmation without sound when notifications are off',
    (tester) async {
      tester.view
        ..physicalSize = const Size(900, 1700)
        ..devicePixelRatio = 1;
      addTearDown(() {
        tester.view
          ..resetPhysicalSize()
          ..resetDevicePixelRatio();
      });

      final gps = _FakeGpsLocationSource();
      final fixture = await createTestFixture(gpsLocationSource: gps);
      addTearDown(fixture.dispose);
      final state = fixture.state;
      await state.updateProfile(
        state.profile.copyWith(accessibilityNeeds: false),
      );
      await state.setNotificationsEnabled(false);
      final parking = state.parkings.first;
      final reservation = await state.confirmReservation(
        parking: parking,
        arrival: DateTime(2027, 1, 25, 10),
        durationHours: 3,
      );
      await state.setGpsEnabled(true);
      state.setTab(2);

      final sound = _FakeArrivalSoundPlayer();
      late BuildContext homeContext;
      await tester.pumpWidget(
        AppScope(
          notifier: state,
          child: MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(.8)),
              child: child!,
            ),
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) {
                homeContext = context;
                return const Scaffold(body: Text('Home route'));
              },
            ),
          ),
        ),
      );
      await tester.pump();
      unawaited(
        Navigator.of(homeContext).push(
          MaterialPageRoute<void>(
            builder: (_) => NavigationScreen(
              parking: parking,
              reservation: reservation,
              arrivalSoundPlayer: sound,
              routingService: RoutingService(
                client: MockClient((_) async => http.Response('', 500)),
                retryDelay: Duration.zero,
                minimumRequestInterval: Duration.zero,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      gps.add(
        GpsLocationEvent.position(
          GpsPositionData(
            point: GeoPoint(parking.latitude, parking.longitude),
            accuracyMeters: 3,
            speedMetersPerSecond: 0,
            timestamp: DateTime(2026, 12, 5, 12),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('parkingArrivalDialog')), findsNothing);
      expect(sound.playCount, 0);
      expect(
        find.byKey(const Key('confirmParkingArrivalInlineButton')),
        findsOneWidget,
      );
      expect(find.text("I've parked my car"), findsOneWidget);
      expect(find.text(parking.name), findsOneWidget);
      expect(state.reservations.single.status, ReservationStatus.confirmed);

      gps.add(
        GpsLocationEvent.position(
          GpsPositionData(
            point: GeoPoint(parking.latitude, parking.longitude),
            accuracyMeters: 3,
            speedMetersPerSecond: 0,
            timestamp: DateTime(2026, 12, 5, 12, 0, 1),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(sound.playCount, 0);
      expect(find.byKey(const Key('parkingArrivalDialog')), findsNothing);

      await tester.tap(
        find.byKey(const Key('confirmParkingArrivalInlineButton')),
      );
      await tester.pumpAndSettle();

      expect(find.text('To Your Destination'), findsOneWidget);
      expect(
        state.reservations
            .singleWhere((item) => item.id == reservation.id)
            .status,
        ReservationStatus.parked,
      );
      expect(sound.disposed, isFalse);
    },
  );

  test('arrival copy is available in French', () {
    final l10n = lookupAppLocalizations(const Locale('fr'));
    expect(l10n.parkingArrivalTitle, 'Vous êtes arrivé à destination !');
    expect(
      l10n.parkingArrivalMessage,
      "Vous êtes arrivé au parking sélectionné. Merci d'utiliser Smart Parking.",
    );
    expect(l10n.parkedMyCar, "J'ai garé mon véhicule");
  });
}

class _FakeArrivalSoundPlayer implements ArrivalSoundPlayer {
  int playCount = 0;
  bool disposed = false;

  @override
  Future<void> play() async {
    playCount++;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
  }
}

class _FakeGpsLocationSource implements GpsLocationSource {
  final _controller = StreamController<GpsLocationEvent>.broadcast(sync: true);

  @override
  Stream<GpsLocationEvent> get events => _controller.stream;

  void add(GpsLocationEvent event) => _controller.add(event);

  @override
  Future<void> start() async {
    _controller.add(const GpsLocationEvent.status(GpsStatus.active));
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> close() => _controller.close();
}
