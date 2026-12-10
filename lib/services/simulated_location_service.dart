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

  static const gareBarcelone = DemoLocation(
    label: 'Gare Barcelone',
    position: GeoPoint(36.795244, 10.180582),
  );

  static const tunisMarine = DemoLocation(
    label: 'Gare TGM \u2013 Tunis Marine',
    position: GeoPoint(36.800556, 10.191944),
  );

  static const laMarsa = DemoLocation(
    label: 'La Marsa',
    position: GeoPoint(36.878180, 10.324660),
  );

  static const centreUrbainNord = DemoLocation(
    label: 'Centre Urbain Nord',
    position: GeoPoint(36.839500, 10.197500),
  );

  static final RegExp _extraWhitespace = RegExp(r'\s+');

  GeoPoint? resolveDestination(String input) {
    final normalized = input
        .trim()
        .toLowerCase()
        .replaceAll(RegExp('[\\u2013\\u2014-]'), ' ')
        .replaceAll(_extraWhitespace, ' ');
    return switch (normalized) {
      'gare barcelone' => gareBarcelone.position,
      'la marsa' => laMarsa.position,
      'centre urbain nord' => centreUrbainNord.position,
      'gare tgm tunis marine' ||
      'gare tgm' ||
      'tunis marine' => tunisMarine.position,
      _ => null,
    };
  }

  DemoLocation? resolve(String input) {
    final normalized = input.trim().toLowerCase().replaceAll(
      _extraWhitespace,
      ' ',
    );
    return normalized == 'central park' ? centralPark : null;
  }
}
