import 'geo_point.dart';
import 'parking.dart';
import 'user_profile.dart';

enum ParkingSearchStatus {
  success,
  noEvAvailable,
  noPmrAvailable,
  noCompatibleSpot,
  noAvailableParking,
}

extension ParkingSearchStatusCode on ParkingSearchStatus {
  String get code => switch (this) {
    ParkingSearchStatus.success => 'SUCCESS',
    ParkingSearchStatus.noEvAvailable => 'NO_EV_AVAILABLE',
    ParkingSearchStatus.noPmrAvailable => 'NO_PMR_AVAILABLE',
    ParkingSearchStatus.noCompatibleSpot => 'NO_COMPATIBLE_SPOT',
    ParkingSearchStatus.noAvailableParking => 'NO_AVAILABLE_PARKING',
  };
}

enum ParkingSort { walkingDistance, drivingDistance, price }

class ParkingSearchQuery {
  const ParkingSearchQuery({
    required this.currentPosition,
    required this.destination,
    required this.vehicleType,
    required this.evPreference,
    required this.requiresPmr,
    required this.maxWalkingDistanceMeters,
    required this.arrival,
    required this.durationMinutes,
    this.sort = ParkingSort.walkingDistance,
    this.ignoreEvForThisSearch = false,
  });

  final GeoPoint currentPosition;
  final GeoPoint destination;
  final VehicleType vehicleType;
  final EvPreference evPreference;
  final bool requiresPmr;
  final int maxWalkingDistanceMeters;
  final DateTime arrival;
  final int durationMinutes;
  final ParkingSort sort;
  final bool ignoreEvForThisSearch;

  ParkingSearchQuery copyWith({
    GeoPoint? currentPosition,
    GeoPoint? destination,
    int? maxWalkingDistanceMeters,
    ParkingSort? sort,
    bool? ignoreEvForThisSearch,
  }) => ParkingSearchQuery(
    currentPosition: currentPosition ?? this.currentPosition,
    destination: destination ?? this.destination,
    vehicleType: vehicleType,
    evPreference: evPreference,
    requiresPmr: requiresPmr,
    maxWalkingDistanceMeters:
        maxWalkingDistanceMeters ?? this.maxWalkingDistanceMeters,
    arrival: arrival,
    durationMinutes: durationMinutes,
    sort: sort ?? this.sort,
    ignoreEvForThisSearch: ignoreEvForThisSearch ?? this.ignoreEvForThisSearch,
  );
}

class ParkingSearchConstraints {
  const ParkingSearchConstraints({
    required this.vehicleType,
    required this.evPreference,
    required this.requiresPmr,
    required this.evTemporarilyDisabled,
  });

  final VehicleType vehicleType;
  final EvPreference evPreference;
  final bool requiresPmr;
  final bool evTemporarilyDisabled;
}

class ParkingSearchAlternatives {
  const ParkingSearchAlternatives({
    required this.hasEvEquipment,
    required this.hasUnavailableEvEquipment,
    required this.hasPmrEquipment,
    required this.hasUnavailablePmrEquipment,
    required this.availableWithoutEvConstraint,
    required this.availableWithoutPmrConstraint,
  });

  final bool hasEvEquipment;
  final bool hasUnavailableEvEquipment;
  final bool hasPmrEquipment;
  final bool hasUnavailablePmrEquipment;
  final int availableWithoutEvConstraint;
  final int availableWithoutPmrConstraint;
}

class ParkingSearchResult {
  const ParkingSearchResult({
    required this.status,
    required this.parkings,
    required this.compatibleSpotCount,
    required this.currentRadiusMeters,
    required this.possibleExpansionRadii,
    required this.constraints,
    required this.alternatives,
    this.searchIdentity,
  });

  final ParkingSearchStatus status;
  final List<Parking> parkings;
  final int compatibleSpotCount;
  final int currentRadiusMeters;
  final List<int> possibleExpansionRadii;
  final ParkingSearchConstraints constraints;
  final ParkingSearchAlternatives alternatives;
  final Object? searchIdentity;

  ParkingSearchResult withParkings(List<Parking> updatedParkings) =>
      ParkingSearchResult(
        status: status,
        parkings: List.unmodifiable(updatedParkings),
        compatibleSpotCount: compatibleSpotCount,
        currentRadiusMeters: currentRadiusMeters,
        possibleExpansionRadii: possibleExpansionRadii,
        constraints: constraints,
        alternatives: alternatives,
        searchIdentity: searchIdentity,
      );

  bool get isSuccess => status == ParkingSearchStatus.success;
}
