import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_parking/data/seed_data.dart';
import 'package:smart_parking/services/database_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test(
    'v4 upgrade adds demo parkings without changing existing data',
    () async {
      sqfliteFfiInit();
      final folder = await Directory.systemTemp.createTemp(
        'parking_migration_',
      );
      final path = '${folder.path}/parking.db';
      final old = DatabaseService(
        factory: databaseFactoryFfiNoIsolate,
        databasePath: path,
      );
      addTearDown(() async {
        await old.close();
        if (await folder.exists()) await folder.delete(recursive: true);
      });
      final db = await old.database;
      await db.delete(
        'parking_spots',
        where: 'parking_id >= ?',
        whereArgs: [17],
      );
      await db.delete('parkings', where: 'id >= ?', whereArgs: [17]);
      await db.update(
        'parkings',
        {'name': 'Existing name'},
        where: 'id = ?',
        whereArgs: [1],
      );
      await db.update(
        'user_profiles',
        {'max_walking_distance_meters': 1000},
        where: 'id = ?',
        whereArgs: [1],
      );
      final spotId = (await db.query(
        'parking_spots',
        columns: ['id'],
        where: 'parking_id = ?',
        whereArgs: [1],
        limit: 1,
      )).single['id'];
      await db.insert('reservations', {
        'user_id': 1,
        'spot_id': spotId,
        'arrival_time': DateTime(2030, 1, 25).millisecondsSinceEpoch,
        'duration_minutes': 60,
        'total_price': 2,
        'status': 'confirmed',
        'created_at': 0,
      });
      await db.execute('PRAGMA user_version = 4');
      await old.close();
      final upgraded = DatabaseService(
        factory: databaseFactoryFfiNoIsolate,
        databasePath: path,
      );
      addTearDown(upgraded.close);
      final migrated = await upgraded.database;
      expect(
        (await migrated.query(
          'parkings',
          where: 'id = ?',
          whereArgs: [1],
        )).single['name'],
        'Existing name',
      );
      expect(
        (await migrated.query(
          'user_profiles',
          where: 'id = ?',
          whereArgs: [1],
        )).single['max_walking_distance_meters'],
        1000,
      );
      expect(await migrated.query('reservations'), hasLength(1));
      for (final seed in parkingSeeds.where((seed) => seed.id >= 17)) {
        expect(
          await migrated.query(
            'parkings',
            where: 'id = ?',
            whereArgs: [seed.id],
          ),
          hasLength(1),
        );
        expect(
          await migrated.query(
            'parking_spots',
            where: 'parking_id = ?',
            whereArgs: [seed.id],
          ),
          hasLength(seed.totalSpots),
        );
      }
      await upgraded.close();
      final reopened = DatabaseService(
        factory: databaseFactoryFfiNoIsolate,
        databasePath: path,
      );
      addTearDown(reopened.close);
      expect(
        await (await reopened.database).query('parkings'),
        hasLength(parkingSeeds.length),
      );
    },
  );

  test(
    'v5 upgrade adds La Marsa Central and preserves existing records',
    () async {
      sqfliteFfiInit();
      final folder = await Directory.systemTemp.createTemp('parking_v6_');
      final path = '${folder.path}/parking.db';
      final old = DatabaseService(
        factory: databaseFactoryFfiNoIsolate,
        databasePath: path,
      );
      final db = await old.database;
      await db.delete(
        'parking_spots',
        where: 'parking_id = ?',
        whereArgs: [23],
      );
      await db.delete('parkings', where: 'id = ?', whereArgs: [23]);
      await db.update(
        'parkings',
        {'name': 'Preserved'},
        where: 'id = ?',
        whereArgs: [1],
      );
      await db.execute('PRAGMA user_version = 5');
      await old.close();
      final upgraded = DatabaseService(
        factory: databaseFactoryFfiNoIsolate,
        databasePath: path,
      );
      addTearDown(() async {
        await upgraded.close();
        if (await folder.exists()) await folder.delete(recursive: true);
      });
      final migrated = await upgraded.database;
      expect(
        (await migrated.query(
          'parkings',
          where: 'id = ?',
          whereArgs: [1],
        )).single['name'],
        'Preserved',
      );
      expect(
        (await migrated.query(
          'parkings',
          where: 'id = ?',
          whereArgs: [23],
        )).single['name'],
        'La Marsa Central',
      );
      final spots = await migrated.query(
        'parking_spots',
        where: 'parking_id = ?',
        whereArgs: [23],
      );
      expect(spots, hasLength(20));
      expect(
        spots.where((spot) => spot['status'] == 'available'),
        hasLength(10),
      );
      expect(
        spots.where(
          (spot) => spot['has_ev_charging'] == 1 || spot['is_pmr'] == 1,
        ),
        isEmpty,
      );
    },
  );

  test(
    'v7 upgrade adds Centre Urbain Nord parkings without changing reservations',
    () async {
      sqfliteFfiInit();
      final folder = await Directory.systemTemp.createTemp('parking_v8_');
      final path = '${folder.path}/parking.db';
      final old = DatabaseService(
        factory: databaseFactoryFfiNoIsolate,
        databasePath: path,
      );
      final db = await old.database;
      await db.delete(
        'parking_spots',
        where: 'parking_id BETWEEN ? AND ?',
        whereArgs: [24, 29],
      );
      await db.delete(
        'parkings',
        where: 'id BETWEEN ? AND ?',
        whereArgs: [24, 29],
      );
      final spotId = (await db.query(
        'parking_spots',
        columns: ['id'],
        where: 'parking_id = ?',
        whereArgs: [1],
        limit: 1,
      )).single['id'];
      await db.insert('reservations', {
        'user_id': 1,
        'spot_id': spotId,
        'arrival_time': 1900000000000,
        'duration_minutes': 60,
        'total_price': 1,
        'status': 'confirmed',
        'created_at': 1,
      });
      await db.execute(
        'ALTER TABLE reservations DROP COLUMN destination_latitude',
      );
      await db.execute(
        'ALTER TABLE reservations DROP COLUMN destination_longitude',
      );
      await db.execute('ALTER TABLE reservations DROP COLUMN destination_name');
      await db.execute('PRAGMA user_version = 7');
      await old.close();
      final upgraded = DatabaseService(
        factory: databaseFactoryFfiNoIsolate,
        databasePath: path,
      );
      addTearDown(() async {
        await upgraded.close();
        if (await folder.exists()) await folder.delete(recursive: true);
      });
      final migrated = await upgraded.database;
      expect(
        (await migrated.query('reservations')).single['status'],
        'confirmed',
      );
      for (var id = 24; id <= 29; id++) {
        expect(
          await migrated.query('parkings', where: 'id = ?', whereArgs: [id]),
          hasLength(1),
        );
        expect(
          await migrated.query(
            'parking_spots',
            where: 'parking_id = ?',
            whereArgs: [id],
          ),
          hasLength(20),
        );
      }
      expect(await migrated.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    },
  );
}
