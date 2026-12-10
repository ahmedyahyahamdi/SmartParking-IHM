import 'package:sqflite/sqflite.dart';

import '../models/parking.dart';
import '../models/geo_point.dart';
import '../models/reservation.dart';
import '../models/user_profile.dart';
import '../services/database_service.dart';

class ReservationRepository {
  ReservationRepository(this._databaseService);

  final DatabaseService _databaseService;

  Future<List<Reservation>> getForUser(int userId) async {
    final db = await _databaseService.database;
    final rows = await db.rawQuery(
      '''
      SELECT r.*, s.parking_id, s.spot_number, p.name AS parking_name,
        p.address AS parking_address
      FROM reservations r
      JOIN parking_spots s ON s.id = r.spot_id
      JOIN parkings p ON p.id = s.parking_id
      WHERE r.user_id = ?
      ORDER BY r.created_at DESC
      ''',
      [userId],
    );
    return rows.map(_fromRow).toList(growable: false);
  }

  Future<Reservation> create({
    required UserProfile profile,
    required Parking parking,
    required DateTime arrival,
    required int durationMinutes,
    int? preferredSpotId,
    bool ignoreEvForThisReservation = false,
    GeoPoint? destinationPosition,
    String? destinationName,
  }) async {
    if (durationMinutes <= 0) {
      throw ArgumentError.value(durationMinutes, 'durationMinutes');
    }
    final db = await _databaseService.database;
    return db.transaction((transaction) async {
      final start = arrival.millisecondsSinceEpoch;
      final end = arrival
          .add(Duration(minutes: durationMinutes))
          .millisecondsSinceEpoch;
      final clauses = <String>[
        's.parking_id = ?',
        "s.status IN ('available', 'reserved')",
        's.vehicle_type = ?',
      ];
      final arguments = <Object?>[parking.id, profile.vehicleType.name];
      if (profile.accessibilityNeeds) clauses.add('s.is_pmr = 1');
      if (!ignoreEvForThisReservation &&
          profile.evPreference == EvPreference.always) {
        clauses.add('s.has_ev_charging = 1');
      }
      if (preferredSpotId != null) {
        clauses.add('s.id = ?');
        arguments.add(preferredSpotId);
      }
      arguments
        ..add(end)
        ..add(start);

      final candidates = await transaction.rawQuery('''
        SELECT s.* FROM parking_spots s
        WHERE ${clauses.join(' AND ')}
          AND NOT EXISTS (
            SELECT 1 FROM reservations r
            WHERE r.spot_id = s.id
              AND r.status IN ('confirmed', 'parked')
              AND r.arrival_time < ?
              AND (r.arrival_time + r.duration_minutes * 60000) > ?
          )
        ORDER BY s.has_ev_charging DESC, s.is_pmr DESC, s.spot_number
        LIMIT 1
        ''', arguments);
      if (candidates.isEmpty) {
        throw StateError('No compatible parking spot is available.');
      }

      final spot = candidates.first;
      final spotId = spot['id']! as int;
      final now = DateTime.now();
      final totalPrice = parking.pricePerHour * durationMinutes / 60;
      final reservationId = await transaction.insert('reservations', {
        'user_id': profile.id,
        'spot_id': spotId,
        'arrival_time': start,
        'duration_minutes': durationMinutes,
        'total_price': totalPrice,
        'status': ReservationStatus.confirmed.name,
        'created_at': now.millisecondsSinceEpoch,
        'destination_latitude': destinationPosition?.latitude,
        'destination_longitude': destinationPosition?.longitude,
        'destination_name': destinationName,
      });

      if (!arrival.isAfter(now) &&
          arrival.add(Duration(minutes: durationMinutes)).isAfter(now)) {
        await transaction.update(
          'parking_spots',
          {'status': 'reserved'},
          where: 'id = ?',
          whereArgs: [spotId],
        );
      }

      return Reservation(
        id: reservationId,
        userId: profile.id,
        spotId: spotId,
        parkingId: parking.id,
        parkingName: parking.name,
        address: parking.address,
        arrival: arrival,
        durationMinutes: durationMinutes,
        spotNumber: spot['spot_number']! as String,
        totalPrice: totalPrice,
        status: ReservationStatus.confirmed,
        createdAt: now,
        destinationPosition: destinationPosition,
        destinationName: destinationName,
      );
    });
  }

  Future<void> cancel(int reservationId) async {
    final db = await _databaseService.database;
    await db.transaction((transaction) async {
      final reservation = await _getRow(transaction, reservationId);
      if (reservation == null) return;
      await transaction.update(
        'reservations',
        {'status': ReservationStatus.cancelled.name},
        where: 'id = ? AND status = ?',
        whereArgs: [reservationId, ReservationStatus.confirmed.name],
      );
      await _releaseIfNotCurrentlyReserved(
        transaction,
        reservation['spot_id']! as int,
      );
    });
  }

  Future<void> markParked(int reservationId) async {
    final db = await _databaseService.database;
    final changed = await db.update(
      'reservations',
      {'status': ReservationStatus.parked.name},
      where: 'id = ? AND status = ?',
      whereArgs: [reservationId, ReservationStatus.confirmed.name],
    );
    if (changed != 1) throw StateError('Reservation is not confirmed.');
  }

  Future<Map<String, Object?>?> _getRow(
    Transaction transaction,
    int reservationId,
  ) async {
    final rows = await transaction.query(
      'reservations',
      where: 'id = ?',
      whereArgs: [reservationId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> _releaseIfNotCurrentlyReserved(
    Transaction transaction,
    int spotId,
  ) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final active =
        Sqflite.firstIntValue(
          await transaction.rawQuery(
            '''
            SELECT COUNT(*) FROM reservations
            WHERE spot_id = ? AND status IN ('confirmed', 'parked')
              AND arrival_time <= ?
              AND (arrival_time + duration_minutes * 60000) > ?
            ''',
            [spotId, now, now],
          ),
        ) ??
        0;
    if (active == 0) {
      await transaction.update(
        'parking_spots',
        {'status': 'available'},
        where: "id = ? AND status = 'reserved'",
        whereArgs: [spotId],
      );
    }
  }

  Reservation _fromRow(Map<String, Object?> row) => Reservation(
    id: row['id']! as int,
    userId: row['user_id']! as int,
    spotId: row['spot_id']! as int,
    parkingId: row['parking_id']! as int,
    parkingName: row['parking_name']! as String,
    address: row['parking_address']! as String,
    arrival: DateTime.fromMillisecondsSinceEpoch(row['arrival_time']! as int),
    durationMinutes: row['duration_minutes']! as int,
    spotNumber: row['spot_number']! as String,
    totalPrice: (row['total_price']! as num).toDouble(),
    status: ReservationStatus.values.byName(row['status']! as String),
    createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at']! as int),
    destinationPosition:
        row['destination_latitude'] == null ||
            row['destination_longitude'] == null
        ? null
        : GeoPoint(
            (row['destination_latitude']! as num).toDouble(),
            (row['destination_longitude']! as num).toDouble(),
          ),
    destinationName: row['destination_name'] as String?,
  );
}
