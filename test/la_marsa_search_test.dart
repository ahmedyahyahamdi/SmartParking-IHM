import 'package:flutter_test/flutter_test.dart';
import 'package:smart_parking/models/geo_point.dart';
import 'package:smart_parking/models/parking_search.dart';
import 'package:smart_parking/models/user_profile.dart';
import 'package:smart_parking/services/distance_service.dart';
import 'package:smart_parking/services/simulated_location_service.dart';

import 'test_database.dart';

void main() {
  const destination = GeoPoint(36.878180, 10.324660);
  const positions = [
    GeoPoint(36.878180, 10.324660),
    GeoPoint(36.8065, 10.1815),
    GeoPoint(48.8566, 2.3522),
  ];

  test('La Marsa resolves to its own coordinates', () {
    const service = SimulatedLocationService();
    for (final name in ['La Marsa', ' LA   MARSA ']) {
      final point = service.resolveDestination(name)!;
      expect(point.latitude, destination.latitude);
      expect(point.longitude, destination.longitude);
    }
  });

  test('La Marsa Central is the only parking within 2 km', () async {
    final fixture = await createTestFixture();
    addTearDown(fixture.dispose);
    final parkings = await fixture.parkingRepository.getActiveParkings(
      arrival: DateTime(2030, 1, 25, 10),
      durationMinutes: 180,
    );
    final nearby = parkings
        .where(
          (parking) =>
              DistanceService().distanceMetersBetween(
                destination,
                GeoPoint(parking.latitude, parking.longitude),
              ) <=
              2000,
        )
        .toList();
    expect(nearby.map((parking) => parking.id), [23]);
    final parking = nearby.single;
    expect(parking.name, 'La Marsa Central');
    expect(parking.address, 'Centre-ville, La Marsa');
    expect(parking.latitude, 36.879400);
    expect(parking.longitude, 10.325000);
    expect(parking.totalSpots, 20);
    expect(parking.availableSpots, 10);
    expect(parking.availablePmrSpots, 0);
    expect(parking.availableEvSpots, 0);
    expect(parking.hasAccessibleSpots, isFalse);
    expect(parking.hasEvCharging, isFalse);
    expect(parking.pricePerHour, 2);
    expect(parking.isCovered, isTrue);
    expect(parking.hasCctv, isTrue);
  });

  test('La Marsa returns the parking only for compatible profiles', () async {
    final fixture = await createTestFixture();
    addTearDown(fixture.dispose);
    final state = fixture.state;
    for (final pmr in [false, true]) {
      for (final ev in EvPreference.values) {
        await state.updateProfile(
          state.profile.copyWith(
            accessibilityNeeds: pmr,
            evPreference: ev,
            maxWalkingDistanceMeters: 500,
          ),
        );
        for (final position in positions) {
          await state.searchDestination('La Marsa', currentPosition: position);
          for (final radius in [500, 1000, 2000]) {
            if (radius != 500) await state.expandSearch(radius);
            final result = state.lastSearchResult!;
            expect(result.currentRadiusMeters, radius);
            if (!pmr && ev != EvPreference.always) {
              expect(result.status, ParkingSearchStatus.success);
              expect(result.parkings.map((parking) => parking.id), [23]);
              expect(result.compatibleSpotCount, greaterThan(0));
            } else {
              expect(
                result.status,
                ev == EvPreference.always
                    ? ParkingSearchStatus.noEvAvailable
                    : ParkingSearchStatus.noPmrAvailable,
              );
              expect(result.parkings, isEmpty);
              expect(result.compatibleSpotCount, 0);
            }
          }
        }
      }
    }
  });
}
