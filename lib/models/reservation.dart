import 'geo_point.dart';

enum ReservationStatus { confirmed, cancelled, parked }

class Reservation {
  const Reservation({
    required this.id,
    required this.userId,
    required this.spotId,
    required this.parkingId,
    required this.parkingName,
    required this.address,
    required this.arrival,
    required this.durationMinutes,
    required this.spotNumber,
    required this.totalPrice,
    required this.status,
    required this.createdAt,
    this.destinationPosition,
    this.destinationName,
  });

  final int id;
  final int userId;
  final int spotId;
  final int parkingId;
  final String parkingName;
  final String address;
  final DateTime arrival;
  final int durationMinutes;
  final String spotNumber;
  final double totalPrice;
  final ReservationStatus status;
  final DateTime createdAt;
  final GeoPoint? destinationPosition;
  final String? destinationName;

  int get durationHours => (durationMinutes / 60).ceil();
  bool get hasArrived => status == ReservationStatus.parked;

  Reservation copyWith({ReservationStatus? status}) => Reservation(
    id: id,
    userId: userId,
    spotId: spotId,
    parkingId: parkingId,
    parkingName: parkingName,
    address: address,
    arrival: arrival,
    durationMinutes: durationMinutes,
    spotNumber: spotNumber,
    totalPrice: totalPrice,
    status: status ?? this.status,
    createdAt: createdAt,
    destinationPosition: destinationPosition,
    destinationName: destinationName,
  );
}
