import '../models/parking.dart';
import '../models/geo_point.dart';
import '../models/parking_search.dart';
import '../models/parking_spot.dart';
import '../models/user_profile.dart';
import '../repositories/parking_repository.dart';
import 'distance_service.dart';

class ParkingSearchService {
  ParkingSearchService({
    required ParkingRepository parkingRepository,
    required DistanceService distanceService,
  }) : _parkingRepository = parkingRepository,
       _distanceService = distanceService;

  final ParkingRepository _parkingRepository;
  final DistanceService _distanceService;

  Future<ParkingSearchResult> search(ParkingSearchQuery query) async {
    final baseParkings = await _parkingRepository.getActiveParkings(
      arrival: query.arrival,
      durationMinutes: query.durationMinutes,
    );
    final parkingsInRadius = <Parking>[];
    final spotsByParking = <int, List<ParkingSpot>>{};

    for (final parking in baseParkings) {
      final enriched = withDistanceMetrics(parking, query);
      final distanceToDestination = _distanceService.distanceMetersBetween(
        query.destination,
        GeoPoint(parking.latitude, parking.longitude),
      );
      if (distanceToDestination > query.maxWalkingDistanceMeters) {
        continue;
      }
      parkingsInRadius.add(enriched);
      spotsByParking[parking.id] = await _parkingRepository.getAvailableSpots(
        parkingId: parking.id,
        arrival: query.arrival,
        durationMinutes: query.durationMinutes,
        vehicleType: query.vehicleType,
      );
    }

    final evRequired =
        !query.ignoreEvForThisSearch &&
        query.evPreference == EvPreference.always;
    final results = <Parking>[];
    var compatibleSpotCount = 0;
    var anyAvailable = false;
    var anyEvAvailable = false;
    var anyPmrAvailable = false;
    var availableWithoutEv = 0;
    var availableWithoutPmr = 0;

    for (final parking in parkingsInRadius) {
      final spots = spotsByParking[parking.id] ?? const <ParkingSpot>[];
      anyAvailable = anyAvailable || spots.isNotEmpty;
      anyEvAvailable =
          anyEvAvailable || spots.any((spot) => spot.hasEvCharging);
      anyPmrAvailable = anyPmrAvailable || spots.any((spot) => spot.isPmr);

      final satisfyingPmr = query.requiresPmr
          ? spots.where((spot) => spot.isPmr)
          : spots;
      final satisfyingEv = evRequired
          ? spots.where((spot) => spot.hasEvCharging)
          : spots;
      availableWithoutEv += satisfyingPmr.length;
      availableWithoutPmr += satisfyingEv.length;

      final compatible = spots
          .where((spot) {
            if (query.requiresPmr && !spot.isPmr) return false;
            if (evRequired && !spot.hasEvCharging) return false;
            return true;
          })
          .toList(growable: false);
      if (compatible.isEmpty) continue;
      compatibleSpotCount += compatible.length;
      results.add(
        parking.copyWith(
          compatibleSpots: compatible.length,
          compatibleEvSpots: compatible
              .where((spot) => spot.hasEvCharging)
              .length,
        ),
      );
    }

    _sort(results, query);
    final hasEvEquipment = parkingsInRadius.any(
      (parking) => parking.hasEvCharging,
    );
    final hasPmrEquipment = parkingsInRadius.any(
      (parking) => parking.hasAccessibleSpots,
    );
    final status = results.isNotEmpty
        ? ParkingSearchStatus.success
        : _emptyStatus(
            evRequired: evRequired,
            requiresPmr: query.requiresPmr,
            anyAvailable: anyAvailable,
            anyEvAvailable: anyEvAvailable,
            anyPmrAvailable: anyPmrAvailable,
          );

    return ParkingSearchResult(
      status: status,
      searchIdentity: Object(),
      parkings: List.unmodifiable(results),
      compatibleSpotCount: compatibleSpotCount,
      currentRadiusMeters: query.maxWalkingDistanceMeters,
      possibleExpansionRadii: [
        for (final radius in const [500, 1000, 2000])
          if (radius > query.maxWalkingDistanceMeters) radius,
      ],
      constraints: ParkingSearchConstraints(
        vehicleType: query.vehicleType,
        evPreference: query.evPreference,
        requiresPmr: query.requiresPmr,
        evTemporarilyDisabled: query.ignoreEvForThisSearch,
      ),
      alternatives: ParkingSearchAlternatives(
        hasEvEquipment: hasEvEquipment,
        hasUnavailableEvEquipment: hasEvEquipment && !anyEvAvailable,
        hasPmrEquipment: hasPmrEquipment,
        hasUnavailablePmrEquipment: hasPmrEquipment && !anyPmrAvailable,
        availableWithoutEvConstraint: availableWithoutEv,
        availableWithoutPmrConstraint: availableWithoutPmr,
      ),
    );
  }

  Parking withDistanceMetrics(Parking parking, ParkingSearchQuery query) {
    final distance = _distanceService.calculate(
      currentPosition: query.currentPosition,
      destination: query.destination,
      parking: parking,
    );
    final destinationDistance = _distanceService
        .distanceMetersBetween(
          query.destination,
          GeoPoint(parking.latitude, parking.longitude),
        )
        .round();
    return parking.copyWith(
      walkingDistanceMeters: destinationDistance,
      walkingDurationSeconds: (destinationDistance / 1.3).round(),
      drivingDistanceMeters: distance.drivingDistanceMeters,
      drivingDurationSeconds: distance.drivingDurationSeconds,
      distancesEstimated: distance.isEstimated,
    );
  }

  Parking withDistanceFromCurrentPosition(
    Parking parking,
    GeoPoint currentPosition,
  ) {
    final parkingPosition = GeoPoint(parking.latitude, parking.longitude);
    final distanceMeters = _distanceService
        .distanceMetersBetween(currentPosition, parkingPosition)
        .round();
    return parking.copyWith(
      walkingDistanceMeters: distanceMeters,
      walkingDurationSeconds: (distanceMeters / 1.3).round(),
      drivingDistanceMeters: distanceMeters,
      drivingDurationSeconds: (distanceMeters / 7).round(),
      distancesEstimated: true,
    );
  }

  ParkingSearchStatus _emptyStatus({
    required bool evRequired,
    required bool requiresPmr,
    required bool anyAvailable,
    required bool anyEvAvailable,
    required bool anyPmrAvailable,
  }) {
    if (!anyAvailable) return ParkingSearchStatus.noAvailableParking;
    if (evRequired && !anyEvAvailable) {
      return ParkingSearchStatus.noEvAvailable;
    }
    if (requiresPmr && !anyPmrAvailable) {
      return ParkingSearchStatus.noPmrAvailable;
    }
    if (evRequired && requiresPmr) {
      return ParkingSearchStatus.noCompatibleSpot;
    }
    return ParkingSearchStatus.noAvailableParking;
  }

  void _sort(List<Parking> results, ParkingSearchQuery query) {
    int baseCompare(Parking a, Parking b) => switch (query.sort) {
      ParkingSort.walkingDistance => a.walkingDistanceMeters.compareTo(
        b.walkingDistanceMeters,
      ),
      ParkingSort.drivingDistance => a.walkingDistanceMeters.compareTo(
        b.walkingDistanceMeters,
      ),
      ParkingSort.price => a.pricePerHour.compareTo(b.pricePerHour),
    };

    results.sort((a, b) {
      if (query.evPreference == EvPreference.ifAvailable &&
          !query.ignoreEvForThisSearch) {
        final evComparison = (b.compatibleEvSpots > 0 ? 1 : 0).compareTo(
          a.compatibleEvSpots > 0 ? 1 : 0,
        );
        if (evComparison != 0) return evComparison;
      }
      return baseCompare(a, b);
    });
  }
}
