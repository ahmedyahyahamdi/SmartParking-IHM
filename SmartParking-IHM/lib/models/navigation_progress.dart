import 'geo_point.dart';
import 'navigation_route.dart';

class NavigationProgress {
  NavigationProgress({
    required this.snappedPosition,
    required this.segmentIndex,
    required this.segmentFraction,
    required this.traveledMeters,
    required this.remainingMeters,
    required this.percentage,
    required this.remainingDurationSeconds,
    required this.estimatedArrival,
    required this.currentSpeedMetersPerSecond,
    required this.nextInstruction,
    required this.instructionIndex,
    required this.distanceToNextManeuverMeters,
    required this.arrived,
    required this.isGpsAccurate,
    required this.updateAccepted,
    required this.accuracyMeters,
    required this.timestamp,
    required List<GeoPoint> traveledPoints,
    required List<GeoPoint> remainingPoints,
  }) : traveledPoints = List.unmodifiable(traveledPoints),
       remainingPoints = List.unmodifiable(remainingPoints);

  final GeoPoint snappedPosition;
  final int segmentIndex;
  final double segmentFraction;
  final double traveledMeters;
  final double remainingMeters;
  final double percentage;
  final int remainingDurationSeconds;
  final DateTime estimatedArrival;
  final double? currentSpeedMetersPerSecond;
  final NavigationInstruction? nextInstruction;
  final int? instructionIndex;
  final double distanceToNextManeuverMeters;
  final bool arrived;
  final bool isGpsAccurate;
  final bool updateAccepted;
  final double? accuracyMeters;
  final DateTime timestamp;
  final List<GeoPoint> traveledPoints;
  final List<GeoPoint> remainingPoints;
}
