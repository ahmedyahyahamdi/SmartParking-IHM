class Parking {
  const Parking({
    required this.id,
    required this.name,
    required this.address,
    required this.city,
    required this.pricePerHour,
    required this.totalSpots,
    required this.availableSpots,
    required this.availableEvSpots,
    required this.availablePmrSpots,
    required this.hasEvCharging,
    required this.hasAccessibleSpots,
    required this.hasCctv,
    required this.isCovered,
    required this.isActive,
    required this.openingHours,
    required this.latitude,
    required this.longitude,
    required this.imageAsset,
    this.walkingDistanceMeters = 0,
    this.walkingDurationSeconds = 0,
    this.drivingDistanceMeters = 0,
    this.drivingDurationSeconds = 0,
    this.compatibleSpots = 0,
    this.compatibleEvSpots = 0,
    this.distancesEstimated = false,
  });

  final int id;
  final String name;
  final String address;
  final String city;
  final double pricePerHour;
  final int totalSpots;
  final int availableSpots;
  final int availableEvSpots;
  final int availablePmrSpots;
  final bool hasEvCharging;
  final bool hasAccessibleSpots;
  final bool hasCctv;
  final bool isCovered;
  final bool isActive;
  final String openingHours;
  final double latitude;
  final double longitude;
  final String imageAsset;
  final int walkingDistanceMeters;
  final int walkingDurationSeconds;
  final int drivingDistanceMeters;
  final int drivingDurationSeconds;
  final int compatibleSpots;
  final int compatibleEvSpots;
  final bool distancesEstimated;

  int get distanceMeters => walkingDistanceMeters;
  int get walkingMinutes => (walkingDurationSeconds / 60).ceil();
  int get drivingMinutes => (drivingDurationSeconds / 60).ceil();

  Parking copyWith({
    int? totalSpots,
    int? availableSpots,
    int? availableEvSpots,
    int? availablePmrSpots,
    int? walkingDistanceMeters,
    int? walkingDurationSeconds,
    int? drivingDistanceMeters,
    int? drivingDurationSeconds,
    int? compatibleSpots,
    int? compatibleEvSpots,
    bool? distancesEstimated,
  }) => Parking(
    id: id,
    name: name,
    address: address,
    city: city,
    pricePerHour: pricePerHour,
    totalSpots: totalSpots ?? this.totalSpots,
    availableSpots: availableSpots ?? this.availableSpots,
    availableEvSpots: availableEvSpots ?? this.availableEvSpots,
    availablePmrSpots: availablePmrSpots ?? this.availablePmrSpots,
    hasEvCharging: hasEvCharging,
    hasAccessibleSpots: hasAccessibleSpots,
    hasCctv: hasCctv,
    isCovered: isCovered,
    isActive: isActive,
    openingHours: openingHours,
    latitude: latitude,
    longitude: longitude,
    imageAsset: imageAsset,
    walkingDistanceMeters: walkingDistanceMeters ?? this.walkingDistanceMeters,
    walkingDurationSeconds:
        walkingDurationSeconds ?? this.walkingDurationSeconds,
    drivingDistanceMeters: drivingDistanceMeters ?? this.drivingDistanceMeters,
    drivingDurationSeconds:
        drivingDurationSeconds ?? this.drivingDurationSeconds,
    compatibleSpots: compatibleSpots ?? this.compatibleSpots,
    compatibleEvSpots: compatibleEvSpots ?? this.compatibleEvSpots,
    distancesEstimated: distancesEstimated ?? this.distancesEstimated,
  );
}
