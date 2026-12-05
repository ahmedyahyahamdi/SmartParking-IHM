import 'user_profile.dart';

enum ParkingSpotStatus { available, occupied, reserved, outOfService }

extension ParkingSpotStatusValue on ParkingSpotStatus {
  String get dbValue => switch (this) {
    ParkingSpotStatus.outOfService => 'out_of_service',
    _ => name,
  };
}

ParkingSpotStatus parkingSpotStatusFromDb(String value) => switch (value) {
  'occupied' => ParkingSpotStatus.occupied,
  'reserved' => ParkingSpotStatus.reserved,
  'out_of_service' => ParkingSpotStatus.outOfService,
  _ => ParkingSpotStatus.available,
};

class ParkingSpot {
  const ParkingSpot({
    required this.id,
    required this.parkingId,
    required this.spotNumber,
    required this.vehicleType,
    required this.hasEvCharging,
    required this.isPmr,
    required this.status,
  });

  final int id;
  final int parkingId;
  final String spotNumber;
  final VehicleType vehicleType;
  final bool hasEvCharging;
  final bool isPmr;
  final ParkingSpotStatus status;
}
