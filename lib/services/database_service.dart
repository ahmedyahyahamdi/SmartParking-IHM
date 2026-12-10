import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../data/seed_data.dart';
import '../models/user_profile.dart';

class DatabaseService {
  DatabaseService({DatabaseFactory? factory, String? databasePath})
    : _factory = factory ?? databaseFactory,
      _databasePath = databasePath;

  static const databaseName = 'smart_parking.db';
  static const databaseVersion = 9;

  final DatabaseFactory _factory;
  final String? _databasePath;
  Database? _database;

  Future<Database> get database async {
    if (_database case final database?) return database;
    final path =
        _databasePath ??
        p.join(await _factory.getDatabasesPath(), databaseName);
    _database = await _factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: databaseVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
          // Android classifies busy_timeout as a query because this PRAGMA
          // returns the effective timeout. Calling execute() routes it to
          // SQLiteDatabase.execSQL(), which rejects queries and aborts the
          // database opening before onCreate can run.
          await db.rawQuery('PRAGMA busy_timeout = 5000');
        },
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
    return _database!;
  }

  Future<void> initialize() async => database;

  Future<void> syncTemporalSpotStatuses([DateTime? at]) async {
    final db = await database;
    final now = (at ?? DateTime.now()).millisecondsSinceEpoch;
    await db.transaction((transaction) async {
      await transaction.rawUpdate(
        '''
        UPDATE parking_spots
        SET status = 'reserved'
        WHERE status = 'available'
          AND EXISTS (
            SELECT 1 FROM reservations r
            WHERE r.spot_id = parking_spots.id
              AND r.status IN ('confirmed', 'parked')
              AND r.arrival_time <= ?
              AND (r.arrival_time + r.duration_minutes * 60000) > ?
          )
        ''',
        [now, now],
      );
      await transaction.rawUpdate(
        '''
        UPDATE parking_spots
        SET status = 'available'
        WHERE status = 'reserved'
          AND NOT EXISTS (
            SELECT 1 FROM reservations r
            WHERE r.spot_id = parking_spots.id
              AND r.status IN ('confirmed', 'parked')
              AND r.arrival_time <= ?
              AND (r.arrival_time + r.duration_minutes * 60000) > ?
          )
        ''',
        [now, now],
      );
    });
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }

  Future<void> _onCreate(Database db, int version) async {
    await _createSchema(db);
    await _insertInitialData(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 1) {
      await _createSchema(db);
      await _insertInitialData(db);
    }

    if (oldVersion < 2) {
      final now = DateTime.now().millisecondsSinceEpoch;

      await db.rawUpdate(
        '''
        UPDATE parking_spots
        SET status = 'occupied'
        WHERE parking_id IN (1, 4)
          AND is_pmr = 1
          AND status IN ('available', 'reserved')
          AND NOT EXISTS (
            SELECT 1 FROM reservations r
            WHERE r.spot_id = parking_spots.id
              AND r.status = 'confirmed'
              AND (r.arrival_time + r.duration_minutes * 60000) > ?
          )
        ''',
        [now],
      );
    }

    if (oldVersion < 3) {
      final smartCentral = parkingSeedById(16);
      if (smartCentral == null) {
        throw StateError('Smart Central seed is missing.');
      }
      await _insertParking(
        db,
        smartCentral,
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    if (oldVersion < 4) {
      // Before v4 the runtime switch was not persisted and always started
      // disabled, despite the seeded database value being enabled. Preserve
      // that effective behaviour while making the preference reliable.
      await db.update('user_profiles', {'battery_saving_mode': 0});
    }

    if (oldVersion < 5) {
      for (final seed in parkingSeeds.where(
        (seed) => seed.id >= 17 && seed.id <= 22,
      )) {
        final existing = await db.query(
          'parkings',
          columns: ['id'],
          where: 'id = ?',
          whereArgs: [seed.id],
        );
        if (existing.isEmpty) await _insertParking(db, seed);
      }
    }

    if (oldVersion < 6) {
      final seed = parkingSeedById(23)!;
      final existing = await db.query(
        'parkings',
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [seed.id],
      );
      if (existing.isEmpty) await _insertParking(db, seed);
    }

    if (oldVersion < 7) {
      await db.execute('''
        CREATE TABLE reservations_v7 (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          user_id INTEGER NOT NULL,
          spot_id INTEGER NOT NULL,
          arrival_time INTEGER NOT NULL,
          duration_minutes INTEGER NOT NULL CHECK(duration_minutes > 0),
          total_price REAL NOT NULL CHECK(total_price >= 0),
          status TEXT NOT NULL CHECK(status IN ('confirmed', 'cancelled', 'parked')),
          created_at INTEGER NOT NULL,
          FOREIGN KEY(user_id) REFERENCES user_profiles(id) ON DELETE RESTRICT,
          FOREIGN KEY(spot_id) REFERENCES parking_spots(id) ON DELETE RESTRICT
        )
      ''');
      await db.execute('''
        INSERT INTO reservations_v7
          (id, user_id, spot_id, arrival_time, duration_minutes, total_price, status, created_at)
        SELECT id, user_id, spot_id, arrival_time, duration_minutes, total_price,
          CASE WHEN status = 'completed' THEN 'parked' ELSE status END, created_at
        FROM reservations
      ''');
      await db.execute('DROP TABLE reservations');
      await db.execute('ALTER TABLE reservations_v7 RENAME TO reservations');
      await db.execute(
        'CREATE INDEX idx_reservations_spot_schedule ON reservations(spot_id, status, arrival_time)',
      );
      await db.execute(
        'CREATE INDEX idx_reservations_user_status ON reservations(user_id, status)',
      );
    }
    if (oldVersion < 8) {
      for (final seed in parkingSeeds.where(
        (seed) => seed.id >= 24 && seed.id <= 29,
      )) {
        final existing = await db.query(
          'parkings',
          columns: ['id'],
          where: 'id = ?',
          whereArgs: [seed.id],
        );
        if (existing.isEmpty) await _insertParking(db, seed);
      }
    }
    if (oldVersion < 8) {
      final columns = (await db.rawQuery(
        'PRAGMA table_info(reservations)',
      )).map((row) => row['name']).toSet();
      for (final column in [
        'destination_latitude',
        'destination_longitude',
        'destination_name',
      ]) {
        if (!columns.contains(column)) {
          final type = column == 'destination_name' ? 'TEXT' : 'REAL';
          await db.execute('ALTER TABLE reservations ADD COLUMN $column $type');
        }
      }
    }
    if (oldVersion < 9) {
      final columns = (await db.rawQuery(
        'PRAGMA table_info(user_profiles)',
      )).map((row) => row['name']).toSet();
      if (!columns.contains('appearance_mode')) {
        await db.execute(
          "ALTER TABLE user_profiles ADD COLUMN appearance_mode TEXT NOT NULL DEFAULT 'system'",
        );
        await db.update('user_profiles', {
          'appearance_mode': 'dark',
        }, where: 'dark_mode = 1');
      }
    }
  }

  Future<void> _createSchema(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE parkings (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        address TEXT NOT NULL,
        city TEXT NOT NULL DEFAULT 'Tunis, Tunisia',
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        price_per_hour REAL NOT NULL CHECK(price_per_hour >= 0),
        opening_hours TEXT NOT NULL,
        image_path TEXT NOT NULL,
        is_covered INTEGER NOT NULL CHECK(is_covered IN (0, 1)),
        has_security INTEGER NOT NULL CHECK(has_security IN (0, 1)),
        is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0, 1))
      )
    ''');
    await db.execute('''
      CREATE TABLE parking_spots (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        parking_id INTEGER NOT NULL,
        spot_number TEXT NOT NULL,
        vehicle_type TEXT NOT NULL
          CHECK(vehicle_type IN ('car', 'motorcycle', 'van')),
        has_ev_charging INTEGER NOT NULL DEFAULT 0
          CHECK(has_ev_charging IN (0, 1)),
        is_pmr INTEGER NOT NULL DEFAULT 0 CHECK(is_pmr IN (0, 1)),
        status TEXT NOT NULL
          CHECK(status IN ('available', 'occupied', 'reserved', 'out_of_service')),
        FOREIGN KEY(parking_id) REFERENCES parkings(id) ON DELETE CASCADE,
        UNIQUE(parking_id, spot_number)
      )
    ''');
    await db.execute('''
      CREATE TABLE user_profiles (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        vehicle_type TEXT NOT NULL
          CHECK(vehicle_type IN ('car', 'motorcycle', 'van')),
        ev_preference TEXT NOT NULL
          CHECK(ev_preference IN ('always', 'if_available', 'never')),
        requires_pmr INTEGER NOT NULL DEFAULT 0 CHECK(requires_pmr IN (0, 1)),
        max_walking_distance_meters INTEGER NOT NULL DEFAULT 500
          CHECK(max_walking_distance_meters > 0),
        notifications_enabled INTEGER NOT NULL DEFAULT 1
          CHECK(notifications_enabled IN (0, 1)),
        dark_mode INTEGER NOT NULL DEFAULT 0 CHECK(dark_mode IN (0, 1)),
        appearance_mode TEXT NOT NULL DEFAULT 'system' CHECK(appearance_mode IN ('system', 'light', 'dark')),
        battery_saving_mode INTEGER NOT NULL DEFAULT 0
          CHECK(battery_saving_mode IN (0, 1)),
        language TEXT NOT NULL DEFAULT 'English (US)'
      )
    ''');
    await db.execute('''
      CREATE TABLE reservations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        spot_id INTEGER NOT NULL,
        arrival_time INTEGER NOT NULL,
        duration_minutes INTEGER NOT NULL CHECK(duration_minutes > 0),
        total_price REAL NOT NULL CHECK(total_price >= 0),
        status TEXT NOT NULL
          CHECK(status IN ('confirmed', 'cancelled', 'parked')),
        created_at INTEGER NOT NULL,
        destination_latitude REAL,
        destination_longitude REAL,
        destination_name TEXT,
        FOREIGN KEY(user_id) REFERENCES user_profiles(id) ON DELETE RESTRICT,
        FOREIGN KEY(spot_id) REFERENCES parking_spots(id) ON DELETE RESTRICT
      )
    ''');

    await db.execute('CREATE INDEX idx_parkings_active ON parkings(is_active)');
    await db.execute('''
      CREATE INDEX idx_spots_parking_status
      ON parking_spots(parking_id, status)
    ''');
    await db.execute('''
      CREATE INDEX idx_spots_capabilities
      ON parking_spots(parking_id, vehicle_type, has_ev_charging, is_pmr, status)
    ''');
    await db.execute('''
      CREATE INDEX idx_reservations_spot_schedule
      ON reservations(spot_id, status, arrival_time)
    ''');
    await db.execute('''
      CREATE INDEX idx_reservations_user_status
      ON reservations(user_id, status)
    ''');
  }

  Future<void> _insertInitialData(DatabaseExecutor db) async {
    final profile = UserProfile.defaults();
    await db.insert('user_profiles', {
      'id': profile.id,
      'name': profile.name,
      'email': profile.email,
      'vehicle_type': profile.vehicleType.name,
      'ev_preference': profile.evPreference.dbValue,
      'requires_pmr': profile.accessibilityNeeds ? 1 : 0,
      'max_walking_distance_meters': profile.maxWalkingDistanceMeters,
      'notifications_enabled': profile.notificationsEnabled ? 1 : 0,
      'dark_mode': 0,
      'appearance_mode': profile.appearanceMode.name,
      'battery_saving_mode': profile.batterySavingMode ? 1 : 0,
      'language': profile.language,
    });

    for (final seed in parkingSeeds) {
      await _insertParking(db, seed);
    }
  }

  Future<void> _insertParking(
    DatabaseExecutor db,
    ParkingSeed seed, {
    ConflictAlgorithm? conflictAlgorithm,
  }) async {
    await db.insert('parkings', {
      'id': seed.id,
      'name': seed.name,
      'address': seed.address,
      'city': 'Tunis, Tunisia',
      'latitude': seed.latitude,
      'longitude': seed.longitude,
      'price_per_hour': seed.pricePerHour,
      'opening_hours': seed.openingHours,
      'image_path': seed.imagePath,
      'is_covered': seed.isCovered ? 1 : 0,
      'has_security': seed.hasSecurity ? 1 : 0,
      'is_active': 1,
    }, conflictAlgorithm: conflictAlgorithm);
    await _insertSpots(db, seed, conflictAlgorithm: conflictAlgorithm);
  }

  Future<void> _insertSpots(
    DatabaseExecutor db,
    ParkingSeed seed, {
    ConflictAlgorithm? conflictAlgorithm,
  }) async {
    final combinedAvailable =
        seed.combinedAvailableSpots ??
        (seed.availableEvSpots > 0 && seed.availablePmrSpots > 0
            ? [
                seed.availableEvSpots,
                seed.availablePmrSpots,
                2,
              ].reduce((a, b) => a < b ? a : b)
            : 0);
    final availableEvOnly = seed.availableEvSpots - combinedAvailable;
    final availablePmrOnly = seed.availablePmrSpots - combinedAvailable;
    var occupiedEvRemaining = seed.evEquipmentCount - seed.availableEvSpots;
    var occupiedPmrRemaining = seed.pmrEquipmentCount - seed.availablePmrSpots;

    for (var index = 0; index < seed.totalSpots; index++) {
      final isAvailable = index < seed.availableSpots;
      var hasEv = false;
      var isPmr = false;

      if (isAvailable) {
        hasEv = index < combinedAvailable + availableEvOnly;
        isPmr =
            index < combinedAvailable ||
            (index >= combinedAvailable + availableEvOnly &&
                index < combinedAvailable + availableEvOnly + availablePmrOnly);
      } else {
        if (occupiedEvRemaining > 0) {
          hasEv = true;
          occupiedEvRemaining--;
        }
        if (occupiedPmrRemaining > 0) {
          isPmr = true;
          occupiedPmrRemaining--;
        }
      }

      final status = isAvailable
          ? 'available'
          : (index - seed.availableSpots) % 19 == 18
          ? 'out_of_service'
          : 'occupied';
      final vehicleType = hasEv || isPmr
          ? 'car'
          : index % 11 == 10
          ? 'van'
          : index % 9 == 8
          ? 'motorcycle'
          : 'car';

      await db.insert('parking_spots', {
        'parking_id': seed.id,
        'spot_number':
            'P-${seed.id.toString().padLeft(2, '0')}-${(index + 1).toString().padLeft(3, '0')}',
        'vehicle_type': vehicleType,
        'has_ev_charging': hasEv ? 1 : 0,
        'is_pmr': isPmr ? 1 : 0,
        'status': status,
      }, conflictAlgorithm: conflictAlgorithm);
    }
  }
}
