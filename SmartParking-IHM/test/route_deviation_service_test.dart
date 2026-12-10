import 'package:flutter_test/flutter_test.dart';
import 'package:smart_parking/models/geo_point.dart';
import 'package:smart_parking/models/navigation_route.dart';
import 'package:smart_parking/models/navigation_tracking_state.dart';
import 'package:smart_parking/services/route_deviation_service.dart';

void main() {
  group('RouteDeviationService', () {
    test('keeps an accurate position near the polyline on route', () {
      final service = RouteDeviationService()..startRoute(_route());

      final state = service.updatePosition(
        position: const GeoPoint(.00005, .001),
        timestamp: DateTime.utc(2026, 12, 3, 12),
        profile: RoutingProfile.auto,
        accuracyMeters: 3,
        speedMetersPerSecond: 5,
      );

      expect(state.status, NavigationTrackingStatus.onRoute);
      expect(state.distanceFromRouteMeters, lessThan(7));
      expect(state.consecutiveOffRoutePositions, 0);
    });

    test('confirms only three distinct consecutive off-route positions', () {
      final service = RouteDeviationService()..startRoute(_route());
      final start = DateTime.utc(2026, 12, 3, 12);

      final first = _offRouteUpdate(service, .0010, start);
      final repeated = _offRouteUpdate(
        service,
        .0010,
        start.add(const Duration(seconds: 1)),
      );
      final second = _offRouteUpdate(
        service,
        .0011,
        start.add(const Duration(seconds: 2)),
      );
      final third = _offRouteUpdate(
        service,
        .0012,
        start.add(const Duration(seconds: 3)),
      );

      expect(first.status, NavigationTrackingStatus.possibleDeviation);
      expect(repeated.consecutiveOffRoutePositions, 1);
      expect(second.consecutiveOffRoutePositions, 2);
      expect(third.status, NavigationTrackingStatus.offRoute);
      expect(third.deviationConfirmed, isTrue);
    });

    test('an inaccurate GPS fix cannot contribute to confirmation', () {
      final service = RouteDeviationService(maximumGpsAccuracyMeters: 40)
        ..startRoute(_route());
      final start = DateTime.utc(2026, 12, 3, 12);
      _offRouteUpdate(service, .0010, start);

      final inaccurate = service.updatePosition(
        position: const GeoPoint(.001, .0011),
        timestamp: start.add(const Duration(seconds: 1)),
        profile: RoutingProfile.auto,
        accuracyMeters: 100,
        speedMetersPerSecond: 4,
      );

      expect(inaccurate.gpsAccurate, isFalse);
      expect(inaccurate.deviationConfirmed, isFalse);
      expect(inaccurate.consecutiveOffRoutePositions, 0);
    });

    test('uses separate driving and walking thresholds', () {
      final pointAboutTwentyFiveMetersAway = const GeoPoint(.000225, .001);
      final driving = RouteDeviationService()..startRoute(_route());
      final walking = RouteDeviationService()..startRoute(_route());
      final timestamp = DateTime.utc(2026, 12, 3, 12);

      final drivingState = driving.updatePosition(
        position: pointAboutTwentyFiveMetersAway,
        timestamp: timestamp,
        profile: RoutingProfile.auto,
        accuracyMeters: 2,
      );
      final walkingState = walking.updatePosition(
        position: pointAboutTwentyFiveMetersAway,
        timestamp: timestamp,
        profile: RoutingProfile.pedestrian,
        accuracyMeters: 2,
      );

      expect(drivingState.status, NavigationTrackingStatus.onRoute);
      expect(walkingState.status, NavigationTrackingStatus.possibleDeviation);
    });

    test('detects prolonged movement opposite to route direction', () {
      final service = RouteDeviationService()..startRoute(_route());
      final start = DateTime.utc(2026, 12, 3, 12);
      service.updatePosition(
        position: const GeoPoint(0, .0026),
        timestamp: start,
        profile: RoutingProfile.auto,
        accuracyMeters: 2,
        speedMetersPerSecond: 8,
        progressSegmentIndex: 2,
      );

      NavigationTrackingState? result;
      for (var index = 1; index <= 3; index++) {
        result = service.updatePosition(
          position: GeoPoint(0, .0026 - index * .0001),
          timestamp: start.add(Duration(seconds: index)),
          profile: RoutingProfile.auto,
          accuracyMeters: 2,
          speedMetersPerSecond: 8,
          progressSegmentIndex: 2,
        );
      }

      expect(result!.consecutiveWrongDirectionPositions, 3);
      expect(result.status, NavigationTrackingStatus.offRoute);
    });

    test('prevents simultaneous reroutes and enforces automatic cooldown', () {
      final service = RouteDeviationService(
        minimumAutomaticRerouteInterval: const Duration(seconds: 15),
      )..startRoute(_route());
      final start = DateTime.utc(2026, 12, 3, 12);
      _confirmDeviation(service, start);

      expect(
        service.beginRerouting(start.add(const Duration(seconds: 3))),
        isTrue,
      );
      expect(
        service.beginRerouting(start.add(const Duration(seconds: 4))),
        isFalse,
      );
      service.markReroutingFailed('offline');
      expect(service.state.status, NavigationTrackingStatus.reroutingFailed);
      expect(
        service.beginRerouting(start.add(const Duration(seconds: 10))),
        isFalse,
      );
      expect(
        service.beginRerouting(start.add(const Duration(seconds: 19))),
        isTrue,
      );
    });

    test('publishes route updated and GPS unavailable recovery states', () {
      final service = RouteDeviationService()..startRoute(_route());
      service.markRouteUpdated(_route());
      expect(service.state.status, NavigationTrackingStatus.routeUpdated);

      service.markGpsUnavailable();
      expect(service.state.status, NavigationTrackingStatus.gpsUnavailable);

      final recovered = service.updatePosition(
        position: const GeoPoint(0, .001),
        timestamp: DateTime.utc(2026, 12, 3, 12),
        profile: RoutingProfile.auto,
        accuracyMeters: 3,
      );
      expect(recovered.status, NavigationTrackingStatus.onRoute);
    });

    test('rejects a recalculated route unrelated to the latest GPS fix', () {
      final service = RouteDeviationService();
      expect(
        service.isRouteRelevant(
          route: _route(),
          position: const GeoPoint(.01, .01),
          accuracyMeters: 3,
        ),
        isFalse,
      );
      expect(
        service.isRouteRelevant(
          route: _route(),
          position: const GeoPoint(.00002, .001),
          accuracyMeters: 3,
        ),
        isTrue,
      );
    });
  });
}

NavigationTrackingState _offRouteUpdate(
  RouteDeviationService service,
  double longitude,
  DateTime timestamp,
) => service.updatePosition(
  position: GeoPoint(.001, longitude),
  timestamp: timestamp,
  profile: RoutingProfile.auto,
  accuracyMeters: 3,
  speedMetersPerSecond: 5,
);

void _confirmDeviation(RouteDeviationService service, DateTime start) {
  for (var index = 0; index < 3; index++) {
    _offRouteUpdate(
      service,
      .001 + index * .0001,
      start.add(Duration(seconds: index)),
    );
  }
}

NavigationRoute _route() => NavigationRoute(
  profile: RoutingProfile.auto,
  points: const [
    GeoPoint(0, 0),
    GeoPoint(0, .001),
    GeoPoint(0, .002),
    GeoPoint(0, .003),
  ],
  distanceMeters: 333,
  durationSeconds: 30,
  instructions: const [],
);
