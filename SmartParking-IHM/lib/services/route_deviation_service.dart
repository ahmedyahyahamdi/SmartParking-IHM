import 'dart:math' as math;

import '../models/geo_point.dart';
import '../models/navigation_route.dart';
import '../models/navigation_tracking_state.dart';

class RouteDeviationService {
  RouteDeviationService({
    this.drivingThresholdMeters = 35,
    this.walkingThresholdMeters = 20,
    this.requiredConsecutivePositions = 3,
    this.maximumGpsAccuracyMeters = 50,
    this.minimumDistinctPositionMeters = 2,
    this.minimumAutomaticRerouteInterval = const Duration(seconds: 15),
    this.wrongDirectionAngleDegrees = 120,
  });

  final double drivingThresholdMeters;
  final double walkingThresholdMeters;
  final int requiredConsecutivePositions;
  final double maximumGpsAccuracyMeters;
  final double minimumDistinctPositionMeters;
  final Duration minimumAutomaticRerouteInterval;
  final double wrongDirectionAngleDegrees;

  NavigationRoute? _route;
  NavigationTrackingState _state =
      const NavigationTrackingState.gpsUnavailable();
  GeoPoint? _lastAccuratePosition;
  bool _lastAccuratePositionWasOnRoute = false;
  int _offRoutePositions = 0;
  int _wrongDirectionPositions = 0;
  bool _rerouteInProgress = false;
  DateTime? _lastAutomaticRerouteAt;

  NavigationTrackingState get state => _state;
  bool get rerouteInProgress => _rerouteInProgress;
  bool get hasConfirmedDeviation => _state.deviationConfirmed;

  void startRoute(NavigationRoute? route, {bool updated = false}) {
    _route = route;
    _lastAccuratePosition = null;
    _lastAccuratePositionWasOnRoute = false;
    _offRoutePositions = 0;
    _wrongDirectionPositions = 0;
    _rerouteInProgress = false;
    _state = NavigationTrackingState(
      status: route == null
          ? NavigationTrackingStatus.gpsUnavailable
          : updated
          ? NavigationTrackingStatus.routeUpdated
          : NavigationTrackingStatus.onRoute,
    );
  }

  NavigationTrackingState updatePosition({
    required GeoPoint position,
    required DateTime timestamp,
    required RoutingProfile profile,
    double? accuracyMeters,
    double? speedMetersPerSecond,
    int? progressSegmentIndex,
  }) {
    final route = _route;
    if (route == null || route.points.isEmpty) {
      return _state = const NavigationTrackingState.gpsUnavailable();
    }
    if (_rerouteInProgress) return _state;

    final accuracy = accuracyMeters == null
        ? null
        : math.max(0.0, accuracyMeters);
    if (accuracy != null && accuracy > maximumGpsAccuracyMeters) {
      _offRoutePositions = 0;
      _wrongDirectionPositions = 0;
      return _state = NavigationTrackingState(
        status: _state.status == NavigationTrackingStatus.routeUpdated
            ? NavigationTrackingStatus.routeUpdated
            : NavigationTrackingStatus.onRoute,
        distanceFromRouteMeters: _state.distanceFromRouteMeters,
        gpsAccurate: false,
      );
    }

    final proximity = _nearestProjection(position, route);
    final baseThreshold = profile == RoutingProfile.auto
        ? drivingThresholdMeters
        : walkingThresholdMeters;
    final effectiveThreshold =
        baseThreshold + math.min(accuracy ?? 0, baseThreshold) * .5;
    final outsideRoute = proximity.distanceMeters > effectiveThreshold;
    final previousPosition = _lastAccuratePosition;
    final distinct =
        previousPosition == null ||
        distanceBetween(previousPosition, position) >=
            minimumDistinctPositionMeters;

    var wrongDirection = false;
    if (distinct &&
        previousPosition != null &&
        _lastAccuratePositionWasOnRoute &&
        !outsideRoute) {
      final movementMeters = distanceBetween(previousPosition, position);
      final minimumMovement = profile == RoutingProfile.auto ? 8.0 : 3.0;
      final moving = speedMetersPerSecond == null || speedMetersPerSecond > .3;
      if (moving && movementMeters >= minimumMovement) {
        final directionSegment = _directionSegment(
          position: position,
          route: route,
          nearestSegmentIndex: proximity.segmentIndex,
          progressSegmentIndex: progressSegmentIndex,
          effectiveThreshold: effectiveThreshold,
        );
        wrongDirection = _isOppositeDirection(
          previousPosition,
          position,
          route.points[directionSegment],
          route.points[directionSegment + 1],
        );
      }
    }

    if (distinct) {
      _lastAccuratePosition = position;
      _lastAccuratePositionWasOnRoute = !outsideRoute;
      if (outsideRoute) {
        _offRoutePositions++;
      } else {
        _offRoutePositions = 0;
      }
      if (wrongDirection) {
        _wrongDirectionPositions++;
      } else {
        _wrongDirectionPositions = 0;
      }
    }

    final confirmed =
        _offRoutePositions >= requiredConsecutivePositions ||
        _wrongDirectionPositions >= requiredConsecutivePositions;
    final possible = _offRoutePositions > 0 || _wrongDirectionPositions > 0;
    final nextStatus = confirmed
        ? NavigationTrackingStatus.offRoute
        : possible
        ? NavigationTrackingStatus.possibleDeviation
        : NavigationTrackingStatus.onRoute;
    final preserveFailure =
        confirmed && _state.status == NavigationTrackingStatus.reroutingFailed;
    _state = NavigationTrackingState(
      status: preserveFailure
          ? NavigationTrackingStatus.reroutingFailed
          : nextStatus,
      distanceFromRouteMeters: proximity.distanceMeters,
      consecutiveOffRoutePositions: _offRoutePositions,
      consecutiveWrongDirectionPositions: _wrongDirectionPositions,
      currentPositionOutsideRoute: outsideRoute,
      deviationConfirmed: confirmed,
      errorMessage: preserveFailure ? _state.errorMessage : null,
    );
    return _state;
  }

  void markGpsUnavailable() {
    _rerouteInProgress = false;
    _offRoutePositions = 0;
    _wrongDirectionPositions = 0;
    _lastAccuratePosition = null;
    _lastAccuratePositionWasOnRoute = false;
    _state = const NavigationTrackingState.gpsUnavailable();
  }

  bool beginRerouting(DateTime timestamp, {bool force = false}) {
    if (_rerouteInProgress || (!force && !_state.deviationConfirmed)) {
      return false;
    }
    final previousRequest = _lastAutomaticRerouteAt;
    if (!force && previousRequest != null) {
      final elapsed = timestamp.difference(previousRequest);
      if (!elapsed.isNegative && elapsed < minimumAutomaticRerouteInterval) {
        return false;
      }
    }
    _rerouteInProgress = true;
    if (!force) _lastAutomaticRerouteAt = timestamp;
    _state = NavigationTrackingState(
      status: NavigationTrackingStatus.rerouting,
      distanceFromRouteMeters: _state.distanceFromRouteMeters,
      consecutiveOffRoutePositions: _offRoutePositions,
      consecutiveWrongDirectionPositions: _wrongDirectionPositions,
      currentPositionOutsideRoute: _state.currentPositionOutsideRoute,
      deviationConfirmed: true,
    );
    return true;
  }

  void markRouteUpdated(NavigationRoute route) {
    startRoute(route, updated: true);
  }

  void markReroutingFailed(String message) {
    _rerouteInProgress = false;
    _state = NavigationTrackingState(
      status: NavigationTrackingStatus.reroutingFailed,
      distanceFromRouteMeters: _state.distanceFromRouteMeters,
      consecutiveOffRoutePositions: _offRoutePositions,
      consecutiveWrongDirectionPositions: _wrongDirectionPositions,
      currentPositionOutsideRoute: true,
      deviationConfirmed: true,
      errorMessage: message,
    );
  }

  bool isRouteRelevant({
    required NavigationRoute route,
    required GeoPoint position,
    double? accuracyMeters,
  }) {
    if (route.points.isEmpty) return false;
    final threshold = route.profile == RoutingProfile.auto
        ? drivingThresholdMeters
        : walkingThresholdMeters;
    final accuracy = accuracyMeters == null
        ? 0.0
        : math.min(math.max(0.0, accuracyMeters), maximumGpsAccuracyMeters);
    return distanceFromRoute(position, route) <= threshold + accuracy;
  }

  double distanceFromRoute(GeoPoint position, NavigationRoute route) {
    if (route.points.isEmpty) return double.infinity;
    if (route.points.length == 1) {
      return distanceBetween(position, route.points.first);
    }
    return _nearestProjection(position, route).distanceMeters;
  }

  _RouteProjection _nearestProjection(
    GeoPoint position,
    NavigationRoute route,
  ) {
    if (route.points.length == 1) {
      return _RouteProjection(
        segmentIndex: 0,
        distanceMeters: distanceBetween(position, route.points.first),
      );
    }
    var best = const _RouteProjection(
      segmentIndex: 0,
      distanceMeters: double.infinity,
    );
    for (var index = 0; index < route.points.length - 1; index++) {
      final distance = _distanceToSegment(
        position,
        route.points[index],
        route.points[index + 1],
      );
      if (distance < best.distanceMeters) {
        best = _RouteProjection(segmentIndex: index, distanceMeters: distance);
      }
    }
    return best;
  }

  int _directionSegment({
    required GeoPoint position,
    required NavigationRoute route,
    required int nearestSegmentIndex,
    required int? progressSegmentIndex,
    required double effectiveThreshold,
  }) {
    if (progressSegmentIndex == null || route.points.length < 2) {
      return nearestSegmentIndex;
    }
    final candidate = progressSegmentIndex.clamp(0, route.points.length - 2);
    final distance = _distanceToSegment(
      position,
      route.points[candidate],
      route.points[candidate + 1],
    );
    return distance <= effectiveThreshold * 1.5
        ? candidate
        : nearestSegmentIndex;
  }

  bool _isOppositeDirection(
    GeoPoint movementStart,
    GeoPoint movementEnd,
    GeoPoint routeStart,
    GeoPoint routeEnd,
  ) {
    final referenceLatitude =
        (movementStart.latitude + movementEnd.latitude) / 2;
    final movement = _localVector(
      movementStart,
      movementEnd,
      referenceLatitude,
    );
    final route = _localVector(routeStart, routeEnd, referenceLatitude);
    final movementLength = math.sqrt(
      movement.$1 * movement.$1 + movement.$2 * movement.$2,
    );
    final routeLength = math.sqrt(route.$1 * route.$1 + route.$2 * route.$2);
    if (movementLength == 0 || routeLength == 0) return false;
    final cosine =
        (movement.$1 * route.$1 + movement.$2 * route.$2) /
        (movementLength * routeLength);
    final limit = math.cos(wrongDirectionAngleDegrees * math.pi / 180);
    return cosine <= limit;
  }

  static (double, double) _localVector(
    GeoPoint start,
    GeoPoint end,
    double referenceLatitude,
  ) {
    final x =
        (end.longitude - start.longitude) *
        math.cos(referenceLatitude * math.pi / 180) *
        _earthRadius *
        math.pi /
        180;
    final y = (end.latitude - start.latitude) * _earthRadius * math.pi / 180;
    return (x, y);
  }

  static double _distanceToSegment(
    GeoPoint point,
    GeoPoint start,
    GeoPoint end,
  ) {
    final referenceLatitude =
        (point.latitude + start.latitude + end.latitude) / 3;
    final segment = _localVector(start, end, referenceLatitude);
    final toPoint = _localVector(start, point, referenceLatitude);
    final lengthSquared = segment.$1 * segment.$1 + segment.$2 * segment.$2;
    final fraction = lengthSquared == 0
        ? 0.0
        : ((toPoint.$1 * segment.$1 + toPoint.$2 * segment.$2) / lengthSquared)
              .clamp(0.0, 1.0);
    final differenceX = toPoint.$1 - segment.$1 * fraction;
    final differenceY = toPoint.$2 - segment.$2 * fraction;
    return math.sqrt(differenceX * differenceX + differenceY * differenceY);
  }

  static const _earthRadius = 6371008.8;

  static double distanceBetween(GeoPoint first, GeoPoint second) {
    final firstLatitude = first.latitude * math.pi / 180;
    final secondLatitude = second.latitude * math.pi / 180;
    final latitudeDelta = secondLatitude - firstLatitude;
    final longitudeDelta = (second.longitude - first.longitude) * math.pi / 180;
    final a =
        math.sin(latitudeDelta / 2) * math.sin(latitudeDelta / 2) +
        math.cos(firstLatitude) *
            math.cos(secondLatitude) *
            math.sin(longitudeDelta / 2) *
            math.sin(longitudeDelta / 2);
    return _earthRadius *
        2 *
        math.atan2(math.sqrt(a), math.sqrt(math.max(0, 1 - a)));
  }
}

class _RouteProjection {
  const _RouteProjection({
    required this.segmentIndex,
    required this.distanceMeters,
  });

  final int segmentIndex;
  final double distanceMeters;
}
