import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_parking/core/theme/app_theme.dart';
import 'package:smart_parking/models/geo_point.dart';
import 'package:smart_parking/models/reservation.dart';
import 'package:smart_parking/providers/app_state.dart';
import 'package:smart_parking/screens/home/home_screen.dart';
import 'package:smart_parking/screens/navigation/navigation_screen.dart';
import 'package:smart_parking/services/distance_service.dart';
import 'package:smart_parking/services/gps_location_service.dart';

import 'test_database.dart';

void main() {
  test('AppState centralizes GPS metadata and the simulated cut-off', () async {
    final source = _FakeGpsLocationSource();
    final fixture = await createTestFixture(gpsLocationSource: source);
    addTearDown(fixture.dispose);
    final state = fixture.state;

    await state.setGpsEnabled(true);
    expect(source.startCalls, 1);
    expect(state.gpsStatus, GpsStatus.checking);

    final timestamp = DateTime.utc(2026, 11, 29, 18, 5, 7);
    source.add(
      GpsLocationEvent.position(
        GpsPositionData(
          point: const GeoPoint(36.801234, 10.189876),
          accuracyMeters: 3.25,
          speedMetersPerSecond: 6.5,
          timestamp: timestamp,
        ),
      ),
    );

    expect(state.locationAvailable, isTrue);
    expect(state.gpsStatus, GpsStatus.active);
    expect(state.lastGpsPosition!.latitude, 36.801234);
    expect(state.lastGpsPosition!.longitude, 10.189876);
    expect(state.gpsAccuracyMeters, 3.25);
    expect(state.gpsSpeedMetersPerSecond, 6.5);
    expect(state.lastGpsPositionAt, timestamp);
    expect(state.effectiveCurrentPosition.latitude, 36.801234);

    await state.setGpsEnabled(false);
    expect(source.stopCalls, 1);
    expect(state.gpsEnabled, isFalse);
    expect(state.locationAvailable, isFalse);
    expect(state.gpsStatus, GpsStatus.simulatedOff);
    expect(state.lastGpsPosition!.latitude, 36.801234);

    source.add(
      GpsLocationEvent.position(
        GpsPositionData(
          point: const GeoPoint(1, 2),
          accuracyMeters: 1,
          speedMetersPerSecond: 1,
          timestamp: timestamp.add(const Duration(seconds: 1)),
        ),
      ),
    );
    expect(state.lastGpsPosition!.latitude, 36.801234);
  });

  test(
    'GPS updates user distance without changing destination search results',
    () async {
      final source = _FakeGpsLocationSource();
      final fixture = await createTestFixture(gpsLocationSource: source);
      addTearDown(fixture.dispose);
      final state = fixture.state;
      await state.updateProfile(
        state.profile.copyWith(accessibilityNeeds: false),
      );
      await state.searchDestination(
        'destination',
        destinationPosition: const GeoPoint(36.8008, 10.1801),
      );
      final initialIds = state.parkings.map((p) => p.id).toList();
      final initialWalking = state.parkings
          .map((p) => p.walkingDistanceMeters)
          .toList();
      expect(initialIds, isNotEmpty);
      await state.setGpsEnabled(true);
      List<int>? previousDriving;
      for (final point in [
        const GeoPoint(36.82, 10.20),
        const GeoPoint(36.85, 10.25),
      ]) {
        source.add(
          GpsLocationEvent.position(
            GpsPositionData(
              point: point,
              accuracyMeters: 3,
              speedMetersPerSecond: 0,
              timestamp: DateTime.now(),
            ),
          ),
        );
        expect(state.parkings.map((p) => p.id).toList(), initialIds);
        expect(
          state.parkings.map((p) => p.walkingDistanceMeters).toList(),
          initialWalking,
        );
        expect(
          state.lastSearchResult!.parkings.map((p) => p.id).toList(),
          initialIds,
        );
        final driving = state.parkings
            .map((p) => p.drivingDistanceMeters)
            .toList();
        if (previousDriving != null) expect(driving, isNot(previousDriving));
        previousDriving = driving;
      }
      await state.expandSearch(1000);
      expect(state.parkings.map((p) => p.id), containsAll(initialIds));
      await state.searchDestination(
        'other',
        destinationPosition: const GeoPoint(48.8566, 2.3522),
      );
      expect(state.parkings, isEmpty);
    },
  );

  testWidgets('Navigation diagnostic refreshes when a GPS position arrives', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(800, 1400)
      ..devicePixelRatio = 1;
    addTearDown(() {
      tester.view
        ..resetPhysicalSize()
        ..resetDevicePixelRatio();
    });
    final source = _FakeGpsLocationSource();
    final fixture = await createTestFixture(gpsLocationSource: source);
    addTearDown(fixture.dispose);
    final state = fixture.state;
    await state.updateProfile(
      state.profile.copyWith(accessibilityNeeds: false),
    );
    final parking = state.parkings.first;
    final reservation = Reservation(
      id: 1,
      userId: state.profile.id,
      spotId: 1,
      parkingId: parking.id,
      parkingName: parking.name,
      address: parking.address,
      arrival: DateTime(2027, 1, 25, 10),
      durationMinutes: 180,
      spotNumber: 'A-01',
      totalPrice: parking.pricePerHour * 3,
      status: ReservationStatus.confirmed,
      createdAt: DateTime(2026, 11, 29),
    );

    await state.setGpsEnabled(true);
    await tester.pumpWidget(
      AppScope(
        notifier: state,
        child: MaterialApp(
          theme: AppTheme.light,
          home: NavigationScreen(parking: parking, reservation: reservation),
        ),
      ),
    );
    expect(find.byKey(const Key('gpsDiagnostic')), findsOneWidget);
    expect(find.byKey(const Key('gpsFallbackNotice')), findsOneWidget);
    expect(find.byKey(const Key('noRouteNotice')), findsOneWidget);

    final initialMapElement = tester.element(
      find.byKey(const Key('interactiveNavigationMap')),
    );
    final initialMarkers = tester.widget<MarkerLayer>(find.byType(MarkerLayer));
    expect(initialMarkers.markers, hasLength(3));
    expect(
      initialMarkers.markers.first.child.key,
      const Key('fallbackPositionMarker'),
    );
    expect(
      initialMarkers.markers.first.point.latitude,
      DistanceService.demoCurrentPosition.latitude,
    );
    expect(
      initialMarkers.markers.first.point.longitude,
      DistanceService.demoCurrentPosition.longitude,
    );
    expect(initialMarkers.markers[1].point.latitude, parking.latitude);
    expect(initialMarkers.markers[1].point.longitude, parking.longitude);
    expect(
      initialMarkers.markers[2].point.latitude,
      DistanceService.demoDestination.latitude,
    );
    expect(
      initialMarkers.markers[2].point.longitude,
      DistanceService.demoDestination.longitude,
    );

    source.add(
      GpsLocationEvent.position(
        GpsPositionData(
          point: const GeoPoint(36.845678, 10.123456),
          accuracyMeters: 2.5,
          speedMetersPerSecond: 4.75,
          timestamp: DateTime(2026, 11, 29, 18, 5, 7),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('36.845678'), findsOneWidget);
    expect(find.text('10.123456'), findsOneWidget);
    expect(find.text('2.5 m'), findsOneWidget);
    expect(find.text('4.8 m/s'), findsOneWidget);
    expect(find.textContaining('6:05:07'), findsOneWidget);
    expect(find.byKey(const Key('gpsFallbackNotice')), findsNothing);
    expect(
      identical(
        initialMapElement,
        tester.element(find.byKey(const Key('interactiveNavigationMap'))),
      ),
      isTrue,
    );

    final updatedMarkers = tester.widget<MarkerLayer>(find.byType(MarkerLayer));
    expect(updatedMarkers.markers.first.child.key, const Key('gpsUserMarker'));
    expect(updatedMarkers.markers.first.point.latitude, 36.845678);
    expect(updatedMarkers.markers.first.point.longitude, 10.123456);

    source.add(const GpsLocationEvent.status(GpsStatus.unavailable));
    await tester.pump();
    await tester.pump();

    expect(find.text('36.845678'), findsNothing);
    expect(find.text('10.123456'), findsNothing);
    expect(find.byKey(const Key('gpsFallbackNotice')), findsOneWidget);
    final fallbackMarkers = tester.widget<MarkerLayer>(
      find.byType(MarkerLayer),
    );
    expect(
      fallbackMarkers.markers.first.child.key,
      const Key('fallbackPositionMarker'),
    );
    expect(
      identical(
        initialMapElement,
        tester.element(find.byKey(const Key('interactiveNavigationMap'))),
      ),
      isTrue,
    );
  });

  testWidgets('Navigation removes the map in battery saving mode', (
    tester,
  ) async {
    final fixture = await createTestFixture();
    addTearDown(fixture.dispose);
    final state = fixture.state;
    await state.updateProfile(
      state.profile.copyWith(accessibilityNeeds: false),
    );
    state.setBatterySavingMode(true);
    final parking = state.parkings.first;
    final reservation = Reservation(
      id: 2,
      userId: state.profile.id,
      spotId: 1,
      parkingId: parking.id,
      parkingName: parking.name,
      address: parking.address,
      arrival: DateTime(2027, 1, 25, 10),
      durationMinutes: 180,
      spotNumber: 'A-01',
      totalPrice: parking.pricePerHour * 3,
      status: ReservationStatus.confirmed,
      createdAt: DateTime(2026, 11, 29),
    );

    await tester.pumpWidget(
      AppScope(
        notifier: state,
        child: MaterialApp(
          theme: AppTheme.light,
          home: NavigationScreen(parking: parking, reservation: reservation),
        ),
      ),
    );

    expect(find.byKey(const Key('navigationMapContainer')), findsNothing);
    expect(find.byType(FlutterMap), findsNothing);
  });

  testWidgets('Home displays the latest real GPS coordinates', (tester) async {
    final source = _FakeGpsLocationSource();
    final fixture = await createTestFixture(gpsLocationSource: source);
    addTearDown(fixture.dispose);
    final state = fixture.state;

    await state.setGpsEnabled(true);
    await tester.pumpWidget(
      AppScope(
        notifier: state,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(body: HomeScreen()),
        ),
      ),
    );
    source.add(
      GpsLocationEvent.position(
        GpsPositionData(
          point: const GeoPoint(36.812345, 10.176543),
          accuracyMeters: 4,
          speedMetersPerSecond: 0,
          timestamp: DateTime(2026, 11, 29, 19),
        ),
      ),
    );
    await tester.pump();

    final field = tester.widget<TextField>(
      find.byKey(const Key('currentLocationField')),
    );
    expect(field.controller!.text, '36.812345, 10.176543');
    expect(field.readOnly, isTrue);
    expect(find.text('GPS active'), findsOneWidget);
  });
}

class _FakeGpsLocationSource implements GpsLocationSource {
  final _controller = StreamController<GpsLocationEvent>.broadcast(sync: true);
  int startCalls = 0;
  int stopCalls = 0;

  @override
  Stream<GpsLocationEvent> get events => _controller.stream;

  void add(GpsLocationEvent event) => _controller.add(event);

  @override
  Future<void> start() async {
    startCalls++;
    add(const GpsLocationEvent.status(GpsStatus.checking));
  }

  @override
  Future<void> stop() async {
    stopCalls++;
  }

  @override
  Future<void> close() => _controller.close();
}
