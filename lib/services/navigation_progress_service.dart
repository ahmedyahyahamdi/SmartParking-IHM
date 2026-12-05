import 'dart:math' as math;

import '../models/geo_point.dart';
import '../models/navigation_progress.dart';
import '../models/navigation_route.dart';

class NavigationProgressService {
  NavigationProgressService({
    this.arrivalThresholdMeters = 20,
    this.maximumGpsAccuracyMeters = 50,
  });

  final double arrivalThresholdMeters;
  final double maximumGpsAccuracyMeters;

  NavigationRoute? _route;
  List<double> _shapeCumulativeMeters = const [];
  List<_InstructionSpan> _instructionSpans = const [];
  NavigationProgress? _progress;
  DateTime? _lastAcceptedTimestamp;

  NavigationProgress? get progress => _progress;

  void startRoute(NavigationRoute? route) {
    _route = route;
    _progress = null;
    _lastAcceptedTimestamp = null;
    if (route == null || route.points.isEmpty) {
      _shapeCumulativeMeters = const [];
      _instructionSpans = const [];
      return;
    }

    final cumulative = <double>[0];
    for (var index = 1; index < route.points.length; index++) {
      cumulative.add(
        cumulative.last +
            _distance(route.points[index - 1], route.points[index]),
      );
    }
    _shapeCumulativeMeters = List.unmodifiable(cumulative);
    _instructionSpans = List.unmodifiable(_buildInstructionSpans(route));
  }

  NavigationProgress? updatePosition({
    required GeoPoint position,
    required DateTime timestamp,
    double? accuracyMeters,
    double? speedMetersPerSecond,
  }) {
    final route = _route;
    if (route == null || route.points.isEmpty) return null;

    final double? accuracy = accuracyMeters == null
        ? null
        : math.max(0.0, accuracyMeters);
    final double? speed = speedMetersPerSecond == null
        ? null
        : math.max(0.0, speedMetersPerSecond);
    final accurate = accuracy == null || accuracy <= maximumGpsAccuracyMeters;
    if (!accurate) {
      return _progress = _buildProgress(
        shapeMeters: _previousShapeMeters,
        segmentIndex: _progress?.segmentIndex ?? 0,
        segmentFraction: _progress?.segmentFraction ?? 0,
        snappedPosition: _progress?.snappedPosition ?? route.points.first,
        rawPosition: position,
        timestamp: timestamp,
        accuracyMeters: accuracy,
        speedMetersPerSecond: speed,
        isGpsAccurate: false,
        updateAccepted: false,
      );
    }

    final candidate = _selectProjection(
      position: position,
      timestamp: timestamp,
      accuracyMeters: accuracy ?? 0,
      speedMetersPerSecond: speed,
    );
    if (candidate == null) {
      return _progress = _buildProgress(
        shapeMeters: _previousShapeMeters,
        segmentIndex: _progress?.segmentIndex ?? 0,
        segmentFraction: _progress?.segmentFraction ?? 0,
        snappedPosition: _progress?.snappedPosition ?? route.points.first,
        rawPosition: position,
        timestamp: timestamp,
        accuracyMeters: accuracy,
        speedMetersPerSecond: speed,
        isGpsAccurate: true,
        updateAccepted: false,
      );
    }

    final monotonicShapeMeters = math.max<double>(
      _previousShapeMeters,
      candidate.shapeMeters,
    );
    final acceptedCandidate = monotonicShapeMeters == candidate.shapeMeters
        ? candidate
        : _projectionAtShapeDistance(monotonicShapeMeters);
    _lastAcceptedTimestamp = timestamp;
    return _progress = _buildProgress(
      shapeMeters: monotonicShapeMeters,
      segmentIndex: acceptedCandidate.segmentIndex,
      segmentFraction: acceptedCandidate.segmentFraction,
      snappedPosition: acceptedCandidate.point,
      rawPosition: position,
      timestamp: timestamp,
      accuracyMeters: accuracy,
      speedMetersPerSecond: speed,
      isGpsAccurate: true,
      updateAccepted: true,
    );
  }

  double get _previousShapeMeters {
    final progress = _progress;
    if (progress == null || _shapeCumulativeMeters.isEmpty) return 0;
    final maximumSegment = _shapeCumulativeMeters.length - 2;
    final segment = progress.segmentIndex
        .clamp(0, maximumSegment < 0 ? 0 : maximumSegment)
        .toInt();
    if (_shapeCumulativeMeters.length == 1) return 0;
    final start = _shapeCumulativeMeters[segment];
    final end = _shapeCumulativeMeters[segment + 1];
    return start + (end - start) * progress.segmentFraction;
  }

  _Projection? _selectProjection({
    required GeoPoint position,
    required DateTime timestamp,
    required double accuracyMeters,
    required double? speedMetersPerSecond,
  }) {
    final route = _route!;
    if (route.points.length == 1) {
      return _Projection(
        point: route.points.first,
        segmentIndex: 0,
        segmentFraction: 0,
        shapeMeters: 0,
        crossTrackMeters: _distance(position, route.points.first),
      );
    }

    final candidates = <_Projection>[];
    for (var index = 0; index < route.points.length - 1; index++) {
      candidates.add(_projectOnSegment(position, index));
    }
    candidates.sort(
      (first, second) =>
          first.crossTrackMeters.compareTo(second.crossTrackMeters),
    );
    final bestCrossTrack = candidates.first.crossTrackMeters;
    final ambiguityRadius = math.max(8, accuracyMeters);
    final nearby = candidates
        .where(
          (candidate) =>
              candidate.crossTrackMeters <= bestCrossTrack + ambiguityRadius,
        )
        .toList(growable: false);

    final previous = _progress;
    final lastAcceptedTimestamp = _lastAcceptedTimestamp;
    if (previous == null || lastAcceptedTimestamp == null) {
      nearby.sort(
        (first, second) => first.shapeMeters.compareTo(second.shapeMeters),
      );
      return nearby.first;
    }

    final previousMeters = _previousShapeMeters;
    final elapsedSeconds = math.max(
      0,
      timestamp.difference(lastAcceptedTimestamp).inMilliseconds / 1000,
    );
    final profileFallbackSpeed = route.profile == RoutingProfile.auto
        ? 55.0
        : 4.5;
    final expectedSpeed = speedMetersPerSecond ?? profileFallbackSpeed;
    final expectedAdvance = expectedSpeed * elapsedSeconds;
    final minimumJump = route.profile == RoutingProfile.auto ? 50.0 : 20.0;
    final maximumAdvance = math.max(
      minimumJump,
      25 + accuracyMeters * 2 + expectedAdvance * 2,
    );
    final backwardTolerance = math.max(8, accuracyMeters * 1.5);
    final plausible = nearby.where((candidate) {
      final delta = candidate.shapeMeters - previousMeters;
      return delta >= -backwardTolerance && delta <= maximumAdvance;
    }).toList();
    if (plausible.isEmpty) return null;

    plausible.sort((first, second) {
      double score(_Projection candidate) {
        final delta = candidate.shapeMeters - previousMeters;
        final backwardPenalty = delta < 0 ? 12.0 : 0.0;
        return candidate.crossTrackMeters +
            (delta - expectedAdvance).abs() * .04 +
            backwardPenalty;
      }

      return score(first).compareTo(score(second));
    });
    return plausible.first;
  }

  _Projection _projectOnSegment(GeoPoint point, int segmentIndex) {
    final start = _route!.points[segmentIndex];
    final end = _route!.points[segmentIndex + 1];
    final referenceLatitude =
        (start.latitude + end.latitude + point.latitude) / 3;
    final metersPerLongitude =
        _earthRadius *
        math.pi /
        180 *
        math.cos(referenceLatitude * math.pi / 180);
    const metersPerLatitude = _earthRadius * math.pi / 180;
    final segmentX = (end.longitude - start.longitude) * metersPerLongitude;
    final segmentY = (end.latitude - start.latitude) * metersPerLatitude;
    final pointX = (point.longitude - start.longitude) * metersPerLongitude;
    final pointY = (point.latitude - start.latitude) * metersPerLatitude;
    final lengthSquared = segmentX * segmentX + segmentY * segmentY;
    final fraction = lengthSquared == 0
        ? 0.0
        : ((pointX * segmentX + pointY * segmentY) / lengthSquared).clamp(
            0.0,
            1.0,
          );
    final projected = GeoPoint(
      start.latitude + (end.latitude - start.latitude) * fraction,
      start.longitude + (end.longitude - start.longitude) * fraction,
    );
    final segmentLength =
        _shapeCumulativeMeters[segmentIndex + 1] -
        _shapeCumulativeMeters[segmentIndex];
    return _Projection(
      point: projected,
      segmentIndex: segmentIndex,
      segmentFraction: fraction,
      shapeMeters:
          _shapeCumulativeMeters[segmentIndex] + segmentLength * fraction,
      crossTrackMeters: _distance(point, projected),
    );
  }

  _Projection _projectionAtShapeDistance(double shapeMeters) {
    final route = _route!;
    if (route.points.length == 1) {
      return _Projection(
        point: route.points.first,
        segmentIndex: 0,
        segmentFraction: 0,
        shapeMeters: 0,
        crossTrackMeters: 0,
      );
    }
    var segment = 0;
    while (segment < _shapeCumulativeMeters.length - 2 &&
        _shapeCumulativeMeters[segment + 1] < shapeMeters) {
      segment++;
    }
    final start = _shapeCumulativeMeters[segment];
    final end = _shapeCumulativeMeters[segment + 1];
    final fraction = end == start
        ? 0.0
        : ((shapeMeters - start) / (end - start)).clamp(0.0, 1.0);
    final first = route.points[segment];
    final second = route.points[segment + 1];
    return _Projection(
      point: GeoPoint(
        first.latitude + (second.latitude - first.latitude) * fraction,
        first.longitude + (second.longitude - first.longitude) * fraction,
      ),
      segmentIndex: segment,
      segmentFraction: fraction,
      shapeMeters: shapeMeters,
      crossTrackMeters: 0,
    );
  }

  NavigationProgress _buildProgress({
    required double shapeMeters,
    required int segmentIndex,
    required double segmentFraction,
    required GeoPoint snappedPosition,
    required GeoPoint rawPosition,
    required DateTime timestamp,
    required double? accuracyMeters,
    required double? speedMetersPerSecond,
    required bool isGpsAccurate,
    required bool updateAccepted,
  }) {
    final route = _route!;
    final totalShapeMeters = _shapeCumulativeMeters.last;
    final shapeRatio = totalShapeMeters <= 0
        ? 0.0
        : (shapeMeters / totalShapeMeters).clamp(0.0, 1.0);
    final routeTotalMeters = route.distanceMeters > 0
        ? route.distanceMeters
        : totalShapeMeters;
    final traveledMeters = routeTotalMeters * shapeRatio;
    final remainingMeters = math.max(0.0, routeTotalMeters - traveledMeters);
    final instructionState = _instructionState(
      traveledMeters,
      routeTotalMeters,
    );
    final remainingDuration = _remainingDuration(
      traveledMeters: traveledMeters,
      remainingMeters: remainingMeters,
      routeTotalMeters: routeTotalMeters,
    );
    final effectiveArrivalRadius =
        arrivalThresholdMeters + (accuracyMeters ?? 0.0);
    final endpointDistance = _distance(rawPosition, route.points.last);
    final arrived =
        shapeRatio >= .9 &&
        remainingMeters <= effectiveArrivalRadius &&
        endpointDistance <= effectiveArrivalRadius;
    final split = _splitShape(segmentIndex, snappedPosition);

    return NavigationProgress(
      snappedPosition: snappedPosition,
      segmentIndex: segmentIndex,
      segmentFraction: segmentFraction,
      traveledMeters: traveledMeters,
      remainingMeters: remainingMeters,
      percentage: shapeRatio * 100,
      remainingDurationSeconds: remainingDuration,
      estimatedArrival: timestamp.add(Duration(seconds: remainingDuration)),
      currentSpeedMetersPerSecond: speedMetersPerSecond,
      nextInstruction: instructionState.instruction,
      instructionIndex: instructionState.index,
      distanceToNextManeuverMeters: instructionState.distanceMeters,
      arrived: arrived,
      isGpsAccurate: isGpsAccurate,
      updateAccepted: updateAccepted,
      accuracyMeters: accuracyMeters,
      timestamp: timestamp,
      traveledPoints: split.$1,
      remainingPoints: split.$2,
    );
  }

  int _remainingDuration({
    required double traveledMeters,
    required double remainingMeters,
    required double routeTotalMeters,
  }) {
    var seconds = 0.0;
    for (final span in _instructionSpans) {
      if (span.instruction.durationSeconds <= 0 ||
          traveledMeters >= span.endRouteMeters) {
        continue;
      }
      if (traveledMeters <= span.startRouteMeters) {
        seconds += span.instruction.durationSeconds;
      } else {
        final length = span.endRouteMeters - span.startRouteMeters;
        if (length > 0) {
          seconds +=
              span.instruction.durationSeconds *
              (span.endRouteMeters - traveledMeters) /
              length;
        }
      }
    }
    if (seconds > 0) return seconds.ceil();
    if (routeTotalMeters <= 0) return 0;
    return (_route!.durationSeconds * remainingMeters / routeTotalMeters)
        .ceil();
  }

  _InstructionState _instructionState(
    double traveledMeters,
    double routeTotalMeters,
  ) {
    for (var index = 0; index < _instructionSpans.length; index++) {
      final span = _instructionSpans[index];
      if (traveledMeters < span.endRouteMeters - .5) {
        return _InstructionState(
          instruction: span.instruction,
          index: index,
          distanceMeters: math.max(0, span.endRouteMeters - traveledMeters),
        );
      }
    }
    return const _InstructionState();
  }

  List<_InstructionSpan> _buildInstructionSpans(NavigationRoute route) {
    if (route.instructions.isEmpty) return const [];
    final shapeTotal = _shapeCumulativeMeters.last;
    final routeTotal = route.distanceMeters > 0
        ? route.distanceMeters
        : shapeTotal;
    final instructionDistanceTotal = route.instructions.fold<double>(
      0,
      (sum, instruction) => sum + math.max(0, instruction.distanceMeters),
    );
    var fallbackStart = 0.0;
    final spans = <_InstructionSpan>[];
    for (final instruction in route.instructions) {
      final beginIndex = instruction.beginShapeIndex;
      final endIndex = instruction.endShapeIndex;
      double start;
      double end;
      if (beginIndex != null &&
          endIndex != null &&
          beginIndex >= 0 &&
          endIndex > beginIndex &&
          endIndex < _shapeCumulativeMeters.length) {
        start = shapeTotal <= 0
            ? 0
            : _shapeCumulativeMeters[beginIndex] / shapeTotal * routeTotal;
        end = shapeTotal <= 0
            ? routeTotal
            : _shapeCumulativeMeters[endIndex] / shapeTotal * routeTotal;
      } else {
        start = fallbackStart;
        final fraction = instructionDistanceTotal > 0
            ? math.max(0, instruction.distanceMeters) / instructionDistanceTotal
            : 1 / route.instructions.length;
        end = math.min(routeTotal, start + routeTotal * fraction);
      }
      if (end <= start) end = math.min(routeTotal, start + .001);
      spans.add(
        _InstructionSpan(
          instruction: instruction,
          startRouteMeters: start,
          endRouteMeters: end,
        ),
      );
      fallbackStart = end;
    }
    if (spans.isNotEmpty && spans.last.endRouteMeters < routeTotal) {
      spans.last = _InstructionSpan(
        instruction: spans.last.instruction,
        startRouteMeters: spans.last.startRouteMeters,
        endRouteMeters: routeTotal,
      );
    }
    return spans;
  }

  (List<GeoPoint>, List<GeoPoint>) _splitShape(
    int segmentIndex,
    GeoPoint snappedPosition,
  ) {
    final points = _route!.points;
    if (points.length == 1) return ([points.first], [points.first]);
    final safeSegment = segmentIndex.clamp(0, points.length - 2).toInt();
    final traveled = <GeoPoint>[...points.take(safeSegment + 1)];
    if (!_samePoint(traveled.last, snappedPosition)) {
      traveled.add(snappedPosition);
    }
    final remaining = <GeoPoint>[snappedPosition];
    for (final point in points.skip(safeSegment + 1)) {
      if (!_samePoint(remaining.last, point)) remaining.add(point);
    }
    return (traveled, remaining);
  }

  static const _earthRadius = 6371008.8;

  static double _distance(GeoPoint first, GeoPoint second) {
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
    return _earthRadius * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  static bool _samePoint(GeoPoint first, GeoPoint second) =>
      (first.latitude - second.latitude).abs() < .000000001 &&
      (first.longitude - second.longitude).abs() < .000000001;
}

class _Projection {
  const _Projection({
    required this.point,
    required this.segmentIndex,
    required this.segmentFraction,
    required this.shapeMeters,
    required this.crossTrackMeters,
  });

  final GeoPoint point;
  final int segmentIndex;
  final double segmentFraction;
  final double shapeMeters;
  final double crossTrackMeters;
}

class _InstructionSpan {
  const _InstructionSpan({
    required this.instruction,
    required this.startRouteMeters,
    required this.endRouteMeters,
  });

  final NavigationInstruction instruction;
  final double startRouteMeters;
  final double endRouteMeters;
}

class _InstructionState {
  const _InstructionState({
    this.instruction,
    this.index,
    this.distanceMeters = 0,
  });

  final NavigationInstruction? instruction;
  final int? index;
  final double distanceMeters;
}
