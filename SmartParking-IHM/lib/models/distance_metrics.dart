class DistanceMetrics {
  const DistanceMetrics({
    required this.drivingDistanceMeters,
    required this.drivingDurationSeconds,
    required this.walkingDistanceMeters,
    required this.walkingDurationSeconds,
    required this.isEstimated,
  });

  final int drivingDistanceMeters;
  final int drivingDurationSeconds;
  final int walkingDistanceMeters;
  final int walkingDurationSeconds;
  final bool isEstimated;
}
