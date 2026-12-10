import '../models/geo_point.dart';
import 'distance_service.dart';

class DemoLocation {
  const DemoLocation({required this.label, required this.position});

  final String label;
  final GeoPoint position;
}

class SimulatedLocationService {
  const SimulatedLocationService();

  static const centralPark = DemoLocation(
    label: 'Central Park',
    position: DistanceService.demoCurrentPosition,
  );

  static final RegExp _extraWhitespace = RegExp(r'\s+');

  DemoLocation? resolve(String input) {
    final normalized = input.trim().toLowerCase().replaceAll(
      _extraWhitespace,
      ' ',
    );
    return normalized == 'central park' ? centralPark : null;
  }
}
