import 'package:flutter_test/flutter_test.dart';
import 'package:smart_parking/services/distance_service.dart';
import 'package:smart_parking/services/simulated_location_service.dart';

void main() {
  const service = SimulatedLocationService();

  test('recognizes Central Park regardless of case and whitespace', () {
    for (final input in [
      'Central Park',
      'central park',
      'CENTRAL PARK',
      '  Central Park  ',
      '  Central   Park  ',
    ]) {
      final location = service.resolve(input);
      expect(location, isNotNull, reason: input);
      expect(location!.label, 'Central Park', reason: input);
      expect(
        location.position,
        DistanceService.demoCurrentPosition,
        reason: input,
      );
    }
  });

  test('rejects empty and locally unknown current locations', () {
    expect(service.resolve(''), isNull);
    expect(service.resolve('   '), isNull);
    expect(service.resolve('City Center'), isNull);
  });
}
