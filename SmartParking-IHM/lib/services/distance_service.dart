import 'dart:math' as math;

import '../data/seed_data.dart';
import '../models/distance_metrics.dart';
import '../models/geo_point.dart';
import '../models/parking.dart';

class DistanceService {
  static const demoCurrentPosition = GeoPoint(36.8065, 10.1815);
  static const demoDestination = GeoPoint(36.8008, 10.1801);

  DistanceMetrics calculate({
    required GeoPoint currentPosition,
    required GeoPoint destination,
    required Parking parking,
  }) {
    if (_isDemoPair(currentPosition, destination)) {
      final seed = parkingSeedById(parking.id);
      if (seed != null) {
        final drivingMeters = (seed.drivingDistanceKm * 1000).round();
        return DistanceMetrics(
          drivingDistanceMeters: drivingMeters,
          drivingDurationSeconds: (drivingMeters / 8.33).round(),
          walkingDistanceMeters: seed.walkingDistanceMeters,
          walkingDurationSeconds: (seed.walkingDistanceMeters / 1.3).round(),
          isEstimated: false,
        );
      }
    }

    final parkingPoint = GeoPoint(parking.latitude, parking.longitude);
    final directDriving = _haversineMeters(currentPosition, parkingPoint);
    final directWalking = _haversineMeters(parkingPoint, destination);
    final drivingMeters = (directDriving * 1.28).round();
    final walkingMeters = (directWalking * 1.15).round();
    return DistanceMetrics(
      drivingDistanceMeters: drivingMeters,
      drivingDurationSeconds: (drivingMeters / 7.0).round(),
      walkingDistanceMeters: walkingMeters,
      walkingDurationSeconds: (walkingMeters / 1.3).round(),
      isEstimated: true,
    );
  }

  bool _isDemoPair(GeoPoint current, GeoPoint destination) =>
      (current.latitude - demoCurrentPosition.latitude).abs() < .00001 &&
      (current.longitude - demoCurrentPosition.longitude).abs() < .00001 &&
      (destination.latitude - demoDestination.latitude).abs() < .00001 &&
      (destination.longitude - demoDestination.longitude).abs() < .00001;

  double distanceMetersBetween(GeoPoint from, GeoPoint to) =>
      _haversineMeters(from, to);

  double _haversineMeters(GeoPoint from, GeoPoint to) {
    const earthRadius = 6371000.0;
    final lat1 = _radians(from.latitude);
    final lat2 = _radians(to.latitude);
    final deltaLat = _radians(to.latitude - from.latitude);
    final deltaLon = _radians(to.longitude - from.longitude);
    final a =
        math.sin(deltaLat / 2) * math.sin(deltaLat / 2) +
        math.cos(lat1) *
            math.cos(lat2) *
            math.sin(deltaLon / 2) *
            math.sin(deltaLon / 2);
    return earthRadius * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  double _radians(double degrees) => degrees * math.pi / 180;
}
