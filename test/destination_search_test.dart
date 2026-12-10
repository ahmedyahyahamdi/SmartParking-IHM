import 'package:flutter_test/flutter_test.dart';
import 'package:smart_parking/models/geo_point.dart';
import 'package:smart_parking/models/parking_search.dart';
import 'package:smart_parking/models/user_profile.dart';
import 'package:smart_parking/services/distance_service.dart';

import 'test_database.dart';

void main() {
  test('destination proximity and filters do not depend on user GPS', () async {
    final fixture = await createTestFixture();
    addTearDown(fixture.dispose);
    final db = await fixture.databaseService.database;
    // Give the test a known combination of available, accessible EV spots.
    await db.rawUpdate(
      "UPDATE parking_spots SET status = 'available' WHERE is_pmr = 1 AND has_ev_charging = 1",
    );
    final arrival = DateTime(2030, 1, 25, 10);
    const destination = DistanceService.demoDestination;
    final positions = [
      DistanceService.demoCurrentPosition,
      const GeoPoint(36.8, 10.18),
      const GeoPoint(48.8566, 2.3522),
    ];
    for (final sort in ParkingSort.values) {
      for (final preference in EvPreference.values) {
        for (final pmr in [false, true]) {
          final results = <ParkingSearchResult>[];
          for (final position in positions) {
            results.add(
              await fixture.searchService.search(
                ParkingSearchQuery(
                  currentPosition: position,
                  destination: destination,
                  vehicleType: VehicleType.car,
                  evPreference: preference,
                  requiresPmr: pmr,
                  maxWalkingDistanceMeters: 5000,
                  arrival: arrival,
                  durationMinutes: 180,
                  sort: sort,
                ),
              ),
            );
          }
          final baseline = results.first;
          expect(baseline.parkings, isNotEmpty);
          for (final result in results.skip(1)) {
            expect(result.status, baseline.status);
            expect(result.compatibleSpotCount, baseline.compatibleSpotCount);
            expect(
              result.parkings.map((p) => p.id).toList(),
              baseline.parkings.map((p) => p.id).toList(),
            );
            expect(
              result.parkings.map((p) => p.walkingDistanceMeters).toList(),
              baseline.parkings.map((p) => p.walkingDistanceMeters).toList(),
            );
            expect(
              result.parkings.map((p) => p.drivingDistanceMeters).toList(),
              isNot(
                baseline.parkings.map((p) => p.drivingDistanceMeters).toList(),
              ),
            );
          }
          if (preference != EvPreference.ifAvailable &&
              sort != ParkingSort.price) {
            final distances = baseline.parkings
                .map((p) => p.walkingDistanceMeters)
                .toList();
            expect(distances, orderedEquals(List<int>.of(distances)..sort()));
          }
          for (final parking in baseline.parkings) {
            final expected = DistanceService()
                .distanceMetersBetween(
                  destination,
                  GeoPoint(parking.latitude, parking.longitude),
                )
                .round();
            expect(parking.walkingDistanceMeters, expected);
            expect(expected, lessThanOrEqualTo(5000));
          }
        }
      }
    }
  });

  test('destination changes inclusion and radius is inclusive', () async {
    final fixture = await createTestFixture();
    addTearDown(fixture.dispose);
    final arrival = DateTime(2030, 1, 25, 10);
    ParkingSearchQuery query(GeoPoint destination, int radius) =>
        ParkingSearchQuery(
          currentPosition: const GeoPoint(48.8566, 2.3522),
          destination: destination,
          vehicleType: VehicleType.car,
          evPreference: EvPreference.never,
          requiresPmr: false,
          maxWalkingDistanceMeters: radius,
          arrival: arrival,
          durationMinutes: 180,
        );
    final nearby = await fixture.searchService.search(
      query(DistanceService.demoDestination, 500),
    );
    final far = await fixture.searchService.search(
      query(const GeoPoint(48.8566, 2.3522), 500),
    );
    expect(nearby.parkings, isNotEmpty);
    expect(far.parkings, isEmpty);
    final edge = nearby.parkings.last;
    final included = await fixture.searchService.search(
      query(DistanceService.demoDestination, edge.walkingDistanceMeters),
    );
    final excluded = await fixture.searchService.search(
      query(DistanceService.demoDestination, edge.walkingDistanceMeters - 1),
    );
    expect(included.parkings.map((p) => p.id), contains(edge.id));
    expect(excluded.parkings.map((p) => p.id), isNot(contains(edge.id)));
  });
}
