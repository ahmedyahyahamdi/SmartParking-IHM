import 'package:flutter_test/flutter_test.dart';
import 'package:smart_parking/models/geo_point.dart';
import 'package:smart_parking/models/parking_search.dart';
import 'package:smart_parking/models/user_profile.dart';
import 'package:smart_parking/services/simulated_location_service.dart';

import 'test_database.dart';

void main() {
  const locations = SimulatedLocationService();
  const barcelona = GeoPoint(36.795244, 10.180582);
  const marine = GeoPoint(36.800556, 10.191944);
  final positions = [
    const GeoPoint(36.8065, 10.1815),
    const GeoPoint(36.795, 10.180),
    const GeoPoint(48.8566, 2.3522),
  ];

  test('named destinations resolve to distinct coordinates', () {
    for (final name in ['Gare Barcelone', ' GARE  BARCELONE ']) {
      final point = locations.resolveDestination(name)!;
      expect(point.latitude, barcelona.latitude);
      expect(point.longitude, barcelona.longitude);
    }
    for (final name in [
      'Gare TGM – Tunis Marine',
      'gare tgm - tunis marine',
      'Tunis Marine',
    ]) {
      final point = locations.resolveDestination(name)!;
      expect(point.latitude, marine.latitude);
      expect(point.longitude, marine.longitude);
    }
    expect(locations.resolveDestination('unknown'), isNull);
  });

  test(
    'Barcelone: standard spaces first, charging after 1 km expansion',
    () async {
      final fixture = await createTestFixture();
      addTearDown(fixture.dispose);
      final state = fixture.state;
      await state.updateProfile(
        state.profile.copyWith(
          accessibilityNeeds: false,
          evPreference: EvPreference.never,
          maxWalkingDistanceMeters: 500,
        ),
      );
      await state.searchDestination('Gare Barcelone');
      expect(state.lastSearchResult!.status, ParkingSearchStatus.success);
      expect(state.parkings, isNotEmpty);
      expect(
        state.parkings.every((p) => p.walkingDistanceMeters <= 500),
        isTrue,
      );
      expect(state.parkings.every((p) => p.availableEvSpots == 0), isTrue);
      await state.updateProfile(
        state.profile.copyWith(evPreference: EvPreference.always),
      );
      List<int>? referenceIds;
      for (final position in positions) {
        await state.searchDestination(
          'Gare Barcelone',
          currentPosition: position,
        );
        expect(
          state.lastSearchResult!.status,
          ParkingSearchStatus.noEvAvailable,
        );
        expect(state.lastSearchResult!.currentRadiusMeters, 500);
        expect(state.lastSearchResult!.possibleExpansionRadii.first, 1000);
        expect(
          state.lastSearchResult!.alternatives.availableWithoutEvConstraint,
          greaterThan(0),
        );
        await state.expandSearch(1000);
        expect(state.lastSearchResult!.status, ParkingSearchStatus.success);
        expect(state.parkings.every((p) => p.compatibleEvSpots > 0), isTrue);
        expect(
          state.parkings.every(
            (p) =>
                p.walkingDistanceMeters > 500 &&
                p.walkingDistanceMeters <= 1000,
          ),
          isTrue,
        );
        final ids = state.parkings.map((p) => p.id).toList();
        if (referenceIds != null) expect(ids, referenceIds);
        referenceIds = ids;
      }
      await state.searchDestination('Gare Barcelone');
      await state.searchWithoutEvForThisSearch();
      expect(state.lastSearchResult!.status, ParkingSearchStatus.success);
      expect(state.lastSearchResult!.constraints.evTemporarilyDisabled, isTrue);
      expect(state.profile.evPreference, EvPreference.always);
    },
  );

  test('Tunis Marine: PMR only after 2 km expansion', () async {
    final fixture = await createTestFixture();
    addTearDown(fixture.dispose);
    final state = fixture.state;
    await state.updateProfile(
      state.profile.copyWith(
        accessibilityNeeds: false,
        evPreference: EvPreference.never,
        maxWalkingDistanceMeters: 500,
      ),
    );
    await state.searchDestination('Gare TGM – Tunis Marine');
    expect(state.lastSearchResult!.status, ParkingSearchStatus.success);
    expect(state.parkings, isNotEmpty);
    expect(state.parkings.every((p) => p.availablePmrSpots == 0), isTrue);
    await state.updateProfile(state.profile.copyWith(accessibilityNeeds: true));
    List<int>? referenceIds;
    for (final position in positions) {
      await state.searchDestination(
        'Gare TGM – Tunis Marine',
        currentPosition: position,
      );
      expect(
        state.lastSearchResult!.status,
        ParkingSearchStatus.noPmrAvailable,
      );
      expect(state.lastSearchResult!.possibleExpansionRadii.first, 1000);
      await state.expandSearch(1000);
      expect(
        state.lastSearchResult!.status,
        ParkingSearchStatus.noPmrAvailable,
      );
      expect(state.lastSearchResult!.possibleExpansionRadii.first, 2000);
      await state.expandSearch(2000);
      expect(state.lastSearchResult!.status, ParkingSearchStatus.success);
      expect(state.parkings.every((p) => p.availablePmrSpots > 0), isTrue);
      expect(
        state.parkings.every(
          (p) =>
              p.walkingDistanceMeters > 1000 && p.walkingDistanceMeters <= 2000,
        ),
        isTrue,
      );
      final ids = state.parkings.map((p) => p.id).toList();
      if (referenceIds != null) expect(ids, referenceIds);
      referenceIds = ids;
    }
    await state.updateProfile(
      state.profile.copyWith(evPreference: EvPreference.always),
    );
    await state.searchDestination('Tunis Marine');
    await state.expandSearch(2000);
    expect(state.parkings, isNotEmpty);
    expect(
      state.parkings.every(
        (p) => p.compatibleEvSpots > 0 && p.compatibleSpots > 0,
      ),
      isTrue,
    );
  });
}
