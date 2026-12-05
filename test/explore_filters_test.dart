import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_parking/core/theme/app_theme.dart';
import 'package:smart_parking/l10n/app_localizations.dart';
import 'package:smart_parking/models/geo_point.dart';
import 'package:smart_parking/providers/app_state.dart';
import 'package:smart_parking/screens/search/available_parking_screen.dart';
import 'package:smart_parking/services/gps_location_service.dart';

import 'test_database.dart';

void main() {
  late TestFixture fixture;
  late _FakeGpsLocationSource gps;

  setUp(() async {
    gps = _FakeGpsLocationSource();
    fixture = await createTestFixture(gpsLocationSource: gps);
  });

  tearDown(() => fixture.dispose());

  test('Explorer starts unfiltered with every active local parking', () async {
    final state = fixture.state;

    expect(state.exploreFilter, isNull);
    expect(state.exploreParkings, isNotEmpty);
    expect(state.filteredExploreParkings, state.exploreParkings);
    expect(
      state.exploreParkings.any((parking) => parking.availableSpots == 0),
      isTrue,
    );

    final idsBeforeProfileChange = state.exploreParkings
        .map((parking) => parking.id)
        .toList();
    await state.updateProfile(state.profile.copyWith(accessibilityNeeds: true));
    expect(
      state.exploreParkings.map((parking) => parking.id),
      idsBeforeProfileChange,
    );
  });

  test(
    'Explorer filters are exclusive, toggleable, and availability-based',
    () {
      final state = fixture.state;

      state.toggleExploreFilter(ParkingFilter.cheapest);
      final prices = state.filteredExploreParkings
          .map((parking) => parking.pricePerHour)
          .toList();
      expect(prices, orderedEquals(List<double>.of(prices)..sort()));

      state.toggleExploreFilter(ParkingFilter.ev);
      expect(state.exploreFilter, ParkingFilter.ev);
      expect(
        state.filteredExploreParkings.every(
          (parking) => parking.availableEvSpots > 0,
        ),
        isTrue,
      );

      state.toggleExploreFilter(ParkingFilter.accessible);
      expect(state.exploreFilter, ParkingFilter.accessible);
      expect(
        state.filteredExploreParkings.every(
          (parking) => parking.availablePmrSpots > 0,
        ),
        isTrue,
      );

      state.toggleExploreFilter(ParkingFilter.accessible);
      expect(state.exploreFilter, isNull);
      expect(
        state.filteredExploreParkings.length,
        state.exploreParkings.length,
      );
    },
  );

  test(
    'Closest recomputes ordering whenever the GPS position changes',
    () async {
      final state = fixture.state;
      await state.setGpsEnabled(true);
      final first = state.exploreParkings.first;
      final last = state.exploreParkings.last;

      gps.emitPosition(GeoPoint(first.latitude, first.longitude));
      state.toggleExploreFilter(ParkingFilter.closest);
      expect(state.filteredExploreParkings.first.id, first.id);

      gps.emitPosition(GeoPoint(last.latitude, last.longitude));
      expect(state.filteredExploreParkings.first.id, last.id);
    },
  );

  test(
    'Closest requested from settings activates on the first GPS fix',
    () async {
      final state = fixture.state;

      await state.requestExploreClosestAndOpenSettings();
      expect(state.exploreClosestPending, isTrue);
      expect(state.exploreFilter, isNull);

      final parking = state.exploreParkings.first;
      gps.emitPosition(GeoPoint(parking.latitude, parking.longitude));

      expect(state.exploreClosestPending, isFalse);
      expect(state.exploreFilter, ParkingFilter.closest);
      expect(state.filteredExploreParkings.first.id, parking.id);
    },
  );

  testWidgets('Closest without GPS offers activation and cancel keeps all', (
    tester,
  ) async {
    final state = fixture.state;
    await tester.pumpWidget(_exploreApp(state));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Closest'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('exploreLocationDialog')), findsOneWidget);
    expect(find.text('Enable your location'), findsOneWidget);
    expect(find.byKey(const Key('exploreEnableGpsButton')), findsOneWidget);

    await tester.tap(find.byKey(const Key('exploreCancelLocationButton')));
    await tester.pumpAndSettle();

    expect(state.exploreFilter, isNull);
    expect(state.filteredExploreParkings.length, state.exploreParkings.length);
  });

  testWidgets('Empty filtered state can restore every parking immediately', (
    tester,
  ) async {
    final state = fixture.state;
    state.exploreParkings = state.exploreParkings
        .map((parking) => parking.copyWith(availableEvSpots: 0))
        .toList();
    state.toggleExploreFilter(ParkingFilter.ev);

    await tester.pumpWidget(_exploreApp(state));
    await tester.pumpAndSettle();

    expect(find.text('No parking matches this filter.'), findsOneWidget);
    final showAllButton = find.byKey(const Key('showAllExploreParkingsButton'));
    tester.widget<FilledButton>(showAllButton).onPressed!.call();
    await tester.pumpAndSettle();

    expect(state.exploreFilter, isNull);
    expect(find.text(state.exploreParkings.first.name), findsWidgets);
  });
}

Widget _exploreApp(AppState state) => AppScope(
  notifier: state,
  child: MaterialApp(
    locale: const Locale('en'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    home: const Scaffold(body: AvailableParkingScreen()),
  ),
);

class _FakeGpsLocationSource implements GpsLocationSource {
  final _events = StreamController<GpsLocationEvent>.broadcast(sync: true);

  @override
  Stream<GpsLocationEvent> get events => _events.stream;

  @override
  Future<void> start() async {}

  void emitPosition(GeoPoint point) {
    _events.add(
      GpsLocationEvent.position(
        GpsPositionData(
          point: point,
          accuracyMeters: 3,
          speedMetersPerSecond: 0,
          timestamp: DateTime.now(),
        ),
      ),
    );
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> close() => _events.close();
}
