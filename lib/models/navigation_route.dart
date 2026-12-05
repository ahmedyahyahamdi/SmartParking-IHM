import 'geo_point.dart';

enum RoutingProfile {
  auto('auto', 'Driving'),
  pedestrian('pedestrian', 'Walking');

  const RoutingProfile(this.apiValue, this.displayName);

  final String apiValue;
  final String displayName;
}

class NavigationInstruction {
  const NavigationInstruction({
    required this.text,
    required this.distanceMeters,
    required this.durationSeconds,
    this.maneuverType,
    this.beginShapeIndex,
    this.endShapeIndex,
  });

  final String text;
  final double distanceMeters;
  final int durationSeconds;
  final int? maneuverType;
  final int? beginShapeIndex;
  final int? endShapeIndex;
}

class NavigationRoute {
  NavigationRoute({
    required this.profile,
    required List<GeoPoint> points,
    required this.distanceMeters,
    required this.durationSeconds,
    required List<NavigationInstruction> instructions,
  }) : points = List.unmodifiable(points),
       instructions = List.unmodifiable(instructions);

  final RoutingProfile profile;
  final List<GeoPoint> points;
  final double distanceMeters;
  final int durationSeconds;
  final List<NavigationInstruction> instructions;

  String? get firstInstruction =>
      instructions.isEmpty ? null : instructions.first.text;
}
