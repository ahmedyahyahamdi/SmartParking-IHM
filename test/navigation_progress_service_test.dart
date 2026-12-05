import 'package:flutter_test/flutter_test.dart';
import 'package:smart_parking/models/geo_point.dart';
import 'package:smart_parking/models/navigation_route.dart';
import 'package:smart_parking/services/navigation_progress_service.dart';

void main() {
  group('NavigationProgressService', () {
    test('projects GPS onto the polyline and follows its full geometry', () {
      final service = NavigationProgressService()..startRoute(_lShapedRoute());

      final progress = service.updatePosition(
        position: const GeoPoint(.0005, .0011),
        accuracyMeters: 4,
        speedMetersPerSecond: 2,
        timestamp: DateTime.utc(2026, 12, 2, 12),
      )!;

      expect(progress.snappedPosition.longitude, closeTo(.001, .000001));
      expect(progress.traveledMeters, closeTo(166.5, 3));
      expect(progress.remainingMeters, closeTo(55.5, 3));
      expect(progress.percentage, closeTo(75, 2));
      expect(progress.traveledPoints, hasLength(3));
      expect(progress.remainingPoints, hasLength(2));
    });

    test('does not jump to a later branch at an intersection', () {
      final route = NavigationRoute(
        profile: RoutingProfile.auto,
        points: const [
          GeoPoint(-.001, 0),
          GeoPoint(0, 0),
          GeoPoint(.001, 0),
          GeoPoint(0, .001),
          GeoPoint(0, 0),
          GeoPoint(0, -.001),
        ],
        distanceMeters: 536,
        durationSeconds: 60,
        instructions: const [],
      );
      final service = NavigationProgressService()..startRoute(route);
      final start = DateTime.utc(2026, 12, 2, 12);
      service.updatePosition(
        position: const GeoPoint(-.0005, 0),
        accuracyMeters: 3,
        speedMetersPerSecond: 20,
        timestamp: start,
      );

      final atCrossing = service.updatePosition(
        position: const GeoPoint(0, 0),
        accuracyMeters: 3,
        speedMetersPerSecond: 20,
        timestamp: start.add(const Duration(seconds: 2)),
      )!;

      expect(atCrossing.traveledMeters, lessThan(140));
      expect(atCrossing.updateAccepted, isTrue);
    });

    test('keeps the last coherent progress when GPS accuracy is poor', () {
      final service = NavigationProgressService(maximumGpsAccuracyMeters: 40)
        ..startRoute(_straightRoute());
      final start = DateTime.utc(2026, 12, 2, 12);
      final good = service.updatePosition(
        position: const GeoPoint(0, .001),
        accuracyMeters: 3,
        speedMetersPerSecond: 0,
        timestamp: start,
      )!;
      final poor = service.updatePosition(
        position: const GeoPoint(0, .0025),
        accuracyMeters: 100,
        speedMetersPerSecond: 0,
        timestamp: start.add(const Duration(seconds: 1)),
      )!;

      expect(poor.traveledMeters, good.traveledMeters);
      expect(poor.isGpsAccurate, isFalse);
      expect(poor.updateAccepted, isFalse);
      expect(poor.currentSpeedMetersPerSecond, 0);
    });

    test('uses maneuver durations and advances to the current instruction', () {
      final route = _straightRoute(
        instructions: const [
          NavigationInstruction(
            text: 'Continue east',
            distanceMeters: 111,
            durationSeconds: 10,
            maneuverType: 8,
            beginShapeIndex: 0,
            endShapeIndex: 1,
          ),
          NavigationInstruction(
            text: 'Turn right',
            distanceMeters: 111,
            durationSeconds: 20,
            maneuverType: 10,
            beginShapeIndex: 1,
            endShapeIndex: 2,
          ),
          NavigationInstruction(
            text: 'Arrive',
            distanceMeters: 111,
            durationSeconds: 30,
            maneuverType: 4,
            beginShapeIndex: 2,
            endShapeIndex: 3,
          ),
        ],
      );
      final service = NavigationProgressService()..startRoute(route);
      final timestamp = DateTime.utc(2026, 12, 2, 12);

      final progress = service.updatePosition(
        position: const GeoPoint(0, .0015),
        accuracyMeters: 2,
        speedMetersPerSecond: 0,
        timestamp: timestamp,
      )!;

      expect(progress.nextInstruction?.text, 'Turn right');
      expect(progress.instructionIndex, 1);
      expect(progress.distanceToNextManeuverMeters, closeTo(55.5, 3));
      expect(progress.remainingDurationSeconds, closeTo(40, 1));
      expect(
        progress.estimatedArrival,
        timestamp.add(const Duration(seconds: 40)),
      );
      expect(progress.currentSpeedMetersPerSecond, 0);
    });

    test(
      'detects arrival only near the endpoint and near route completion',
      () {
        final service = NavigationProgressService(arrivalThresholdMeters: 20)
          ..startRoute(_straightRoute());
        final timestamp = DateTime.utc(2026, 12, 2, 12);

        final arrived = service.updatePosition(
          position: const GeoPoint(0, .00292),
          accuracyMeters: 4,
          speedMetersPerSecond: 0,
          timestamp: timestamp,
        )!;

        expect(arrived.arrived, isTrue);
        expect(arrived.remainingMeters, lessThan(20));
      },
    );
  });
}

NavigationRoute _lShapedRoute() => NavigationRoute(
  profile: RoutingProfile.pedestrian,
  points: const [GeoPoint(0, 0), GeoPoint(0, .001), GeoPoint(.001, .001)],
  distanceMeters: 222,
  durationSeconds: 180,
  instructions: const [],
);

NavigationRoute _straightRoute({
  List<NavigationInstruction> instructions = const [],
}) => NavigationRoute(
  profile: RoutingProfile.auto,
  points: const [
    GeoPoint(0, 0),
    GeoPoint(0, .001),
    GeoPoint(0, .002),
    GeoPoint(0, .003),
  ],
  distanceMeters: 333,
  durationSeconds: 60,
  instructions: instructions,
);
