import 'package:sqflite/sqflite.dart';

import '../models/parking.dart';
import '../models/parking_spot.dart';
import '../models/user_profile.dart';
import '../services/database_service.dart';

class ParkingRepository {
  ParkingRepository(this._databaseService);

  final DatabaseService _databaseService;

  Future<List<Parking>> getActiveParkings({
    required DateTime arrival,
    required int durationMinutes,
  }) async {
    await _databaseService.syncTemporalSpotStatuses();
    final db = await _databaseService.database;
    final start = arrival.millisecondsSinceEpoch;
    final end = arrival
        .add(Duration(minutes: durationMinutes))
        .millisecondsSinceEpoch;
    final rows = await db.rawQuery(
      '''
      SELECT
        p.*,
        COUNT(s.id) AS total_spots,
        SUM(CASE WHEN s.has_ev_charging = 1 THEN 1 ELSE 0 END)
          AS ev_equipment_count,
        SUM(CASE WHEN s.is_pmr = 1 THEN 1 ELSE 0 END)
          AS pmr_equipment_count,
        SUM(CASE WHEN ${_availableForInterval('s')} THEN 1 ELSE 0 END)
          AS available_spots,
        SUM(CASE WHEN s.has_ev_charging = 1
          AND ${_availableForInterval('s')} THEN 1 ELSE 0 END)
          AS available_ev_spots,
        SUM(CASE WHEN s.is_pmr = 1
          AND ${_availableForInterval('s')} THEN 1 ELSE 0 END)
          AS available_pmr_spots
      FROM parkings p
      LEFT JOIN parking_spots s ON s.parking_id = p.id
      WHERE p.is_active = 1
      GROUP BY p.id
      ORDER BY p.id
      ''',
      [end, start, end, start, end, start],
    );
    return rows.map(_parkingFromRow).toList(growable: false);
  }

  Future<Parking?> getParkingById(
    int parkingId, {
    required DateTime arrival,
    required int durationMinutes,
  }) async {
    await _databaseService.syncTemporalSpotStatuses();
    final db = await _databaseService.database;
    final start = arrival.millisecondsSinceEpoch;
    final end = arrival
        .add(Duration(minutes: durationMinutes))
        .millisecondsSinceEpoch;
    final rows = await db.rawQuery(
      '''
      SELECT
        p.*,
        COUNT(s.id) AS total_spots,
        SUM(CASE WHEN s.has_ev_charging = 1 THEN 1 ELSE 0 END)
          AS ev_equipment_count,
        SUM(CASE WHEN s.is_pmr = 1 THEN 1 ELSE 0 END)
          AS pmr_equipment_count,
        SUM(CASE WHEN ${_availableForInterval('s')} THEN 1 ELSE 0 END)
          AS available_spots,
        SUM(CASE WHEN s.has_ev_charging = 1
          AND ${_availableForInterval('s')} THEN 1 ELSE 0 END)
          AS available_ev_spots,
        SUM(CASE WHEN s.is_pmr = 1
          AND ${_availableForInterval('s')} THEN 1 ELSE 0 END)
          AS available_pmr_spots
      FROM parkings p
      LEFT JOIN parking_spots s ON s.parking_id = p.id
      WHERE p.id = ?
      GROUP BY p.id
      ''',
      [end, start, end, start, end, start, parkingId],
    );
    return rows.isEmpty ? null : _parkingFromRow(rows.first);
  }

  Future<List<ParkingSpot>> getAvailableSpots({
    required int parkingId,
    required DateTime arrival,
    required int durationMinutes,
    VehicleType? vehicleType,
  }) async {
    await _databaseService.syncTemporalSpotStatuses();
    final db = await _databaseService.database;
    final start = arrival.millisecondsSinceEpoch;
    final end = arrival
        .add(Duration(minutes: durationMinutes))
        .millisecondsSinceEpoch;
    final vehicleClause = vehicleType == null ? '' : 'AND s.vehicle_type = ?';
    final arguments = <Object?>[parkingId, end, start];
    if (vehicleType != null) arguments.add(vehicleType.name);
    final rows = await db.rawQuery('''
      SELECT s.*
      FROM parking_spots s
      WHERE s.parking_id = ?
        AND s.status IN ('available', 'reserved')
        AND NOT EXISTS (
          SELECT 1 FROM reservations r
          WHERE r.spot_id = s.id
            AND r.status IN ('confirmed', 'parked')
            AND r.arrival_time < ?
            AND (r.arrival_time + r.duration_minutes * 60000) > ?
        )
        $vehicleClause
      ORDER BY s.spot_number
      ''', arguments);
    return rows.map(_spotFromRow).toList(growable: false);
  }

  Future<List<ParkingSpot>> getAllSpots(int parkingId) async {
    final db = await _databaseService.database;
    final rows = await db.query(
      'parking_spots',
      where: 'parking_id = ?',
      whereArgs: [parkingId],
      orderBy: 'spot_number',
    );
    return rows.map(_spotFromRow).toList(growable: false);
  }

  Future<int> countParkings() async {
    final db = await _databaseService.database;
    return Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM parkings'),
        ) ??
        0;
  }

  Future<int> countSpots() async {
    final db = await _databaseService.database;
    return Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM parking_spots'),
        ) ??
        0;
  }

  static String _availableForInterval(String alias) =>
      '''
    $alias.status IN ('available', 'reserved')
    AND NOT EXISTS (
      SELECT 1 FROM reservations r
      WHERE r.spot_id = $alias.id
        AND r.status IN ('confirmed', 'parked')
        AND r.arrival_time < ?
        AND (r.arrival_time + r.duration_minutes * 60000) > ?
    )
  ''';

  Parking _parkingFromRow(Map<String, Object?> row) => Parking(
    id: row['id']! as int,
    name: row['name']! as String,
    address: row['address']! as String,
    city: row['city']! as String,
    pricePerHour: (row['price_per_hour']! as num).toDouble(),
    totalSpots: (row['total_spots'] as num?)?.toInt() ?? 0,
    availableSpots: (row['available_spots'] as num?)?.toInt() ?? 0,
    availableEvSpots: (row['available_ev_spots'] as num?)?.toInt() ?? 0,
    availablePmrSpots: (row['available_pmr_spots'] as num?)?.toInt() ?? 0,
    hasEvCharging: ((row['ev_equipment_count'] as num?)?.toInt() ?? 0) > 0,
    hasAccessibleSpots:
        ((row['pmr_equipment_count'] as num?)?.toInt() ?? 0) > 0,
    hasCctv: row['has_security'] == 1,
    isCovered: row['is_covered'] == 1,
    isActive: row['is_active'] == 1,
    openingHours: row['opening_hours']! as String,
    latitude: (row['latitude']! as num).toDouble(),
    longitude: (row['longitude']! as num).toDouble(),
    imageAsset: row['image_path']! as String,
  );

  ParkingSpot _spotFromRow(Map<String, Object?> row) => ParkingSpot(
    id: row['id']! as int,
    parkingId: row['parking_id']! as int,
    spotNumber: row['spot_number']! as String,
    vehicleType: VehicleType.values.byName(row['vehicle_type']! as String),
    hasEvCharging: row['has_ev_charging'] == 1,
    isPmr: row['is_pmr'] == 1,
    status: parkingSpotStatusFromDb(row['status']! as String),
  );
}
