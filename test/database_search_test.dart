import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_parking/data/seed_data.dart';
import 'package:smart_parking/models/geo_point.dart';
import 'package:smart_parking/models/parking_search.dart';
import 'package:smart_parking/models/user_profile.dart';
import 'package:smart_parking/repositories/parking_repository.dart';
import 'package:smart_parking/repositories/reservation_repository.dart';
import 'package:smart_parking/repositories/user_profile_repository.dart';
import 'package:smart_parking/services/database_service.dart';
import 'package:smart_parking/services/distance_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'test_database.dart';

final _arrival = DateTime(2030, 1, 25, 10);

ParkingSearchQuery _query({
  int radius = 500,
  EvPreference evPreference = EvPreference.never,
  bool requiresPmr = false,
  bool ignoreEv = false,
  GeoPoint destination = DistanceService.demoDestination,
}) => ParkingSearchQuery(
  currentPosition: DistanceService.demoCurrentPosition,
  destination: destination,
  vehicleType: VehicleType.car,
  evPreference: evPreference,
  requiresPmr: requiresPmr,
  maxWalkingDistanceMeters: radius,
  arrival: _arrival,
  durationMinutes: 180,
  ignoreEvForThisSearch: ignoreEv,
);

void main() {
  late TestFixture fixture;

  setUp(() async => fixture = await createTestFixture());
  tearDown(() => fixture.dispose());

  test('seeds parkings and individual spots with exact availability', () async {
    final database = await fixture.databaseService.database;
    final foreignKeys = await database.rawQuery('PRAGMA foreign_keys');
    expect(foreignKeys.single.values.single, 1);
    expect(
      await database.rawQuery("PRAGMA foreign_key_list('reservations')"),
      hasLength(2),
    );
    expect(
      await fixture.parkingRepository.countParkings(),
      parkingSeeds.length,
    );
    expect(
      await fixture.parkingRepository.countSpots(),
      parkingSeeds.fold<int>(0, (sum, seed) => sum + seed.totalSpots),
    );

    final parkings = await fixture.parkingRepository.getActiveParkings(
      arrival: _arrival,
      durationMinutes: 180,
    );
    for (final seed in parkingSeeds) {
      final parking = parkings.singleWhere((item) => item.id == seed.id);
      expect(parking.availableSpots, seed.availableSpots, reason: seed.name);
      expect(
        parking.availableEvSpots,
        seed.availableEvSpots,
        reason: '${seed.name} EV',
      );
      expect(
        parking.availablePmrSpots,
        seed.availablePmrSpots,
        reason: '${seed.name} PMR',
      );
    }

    final smartCentral = parkings.singleWhere((parking) => parking.id == 16);
    expect(smartCentral.name, 'Smart Central');
    expect(smartCentral.address, 'Centre-ville, Tunis');
    expect(smartCentral.latitude, 36.800190);
    expect(smartCentral.longitude, 10.180402);
    expect(smartCentral.totalSpots, 50);
    expect(smartCentral.availableSpots, 30);
    expect(smartCentral.availablePmrSpots, 0);
    expect(smartCentral.availableEvSpots, 4);
    expect(smartCentral.pricePerHour, 1);
    expect(smartCentral.isCovered, isTrue);
    expect(smartCentral.hasCctv, isTrue);
    expect(smartCentral.openingHours, '24/7');
  });

  test(
    'version 3 migration adds only Smart Central to an existing database',
    () async {
      sqfliteFfiInit();
      final tempDirectory = await Directory.systemTemp.createTemp(
        'smart_parking_migration_',
      );
      final databasePath = '${tempDirectory.path}/migration.db';
      DatabaseService? databaseService;
      addTearDown(() async {
        await databaseService?.close();
        if (await tempDirectory.exists()) {
          await tempDirectory.delete(recursive: true);
        }
      });

      databaseService = DatabaseService(
        factory: databaseFactoryFfiNoIsolate,
        databasePath: databasePath,
      );
      final versionThreeDatabase = await databaseService.database;
      await versionThreeDatabase.delete(
        'parkings',
        where: 'id = ?',
        whereArgs: [16],
      );
      await versionThreeDatabase.update(
        'parkings',
        {'name': 'Existing City Center'},
        where: 'id = ?',
        whereArgs: [1],
      );
      await versionThreeDatabase.update(
        'user_profiles',
        {'max_walking_distance_meters': 1000},
        where: 'id = ?',
        whereArgs: [1],
      );
      await versionThreeDatabase.execute('PRAGMA user_version = 2');
      await databaseService.close();

      databaseService = DatabaseService(
        factory: databaseFactoryFfiNoIsolate,
        databasePath: databasePath,
      );
      final migratedDatabase = await databaseService.database;
      final repository = ParkingRepository(databaseService);
      final parkings = await repository.getActiveParkings(
        arrival: _arrival,
        durationMinutes: 180,
      );
      final smartCentral = parkings.singleWhere((parking) => parking.id == 16);
      final smartCentralSpots = await repository.getAllSpots(16);
      final existingCityCenter = parkings.singleWhere(
        (parking) => parking.id == 1,
      );
      final profile = await UserProfileRepository(databaseService).load(1);

      expect(
        (await migratedDatabase.rawQuery(
          'PRAGMA user_version',
        )).single.values.single,
        DatabaseService.databaseVersion,
      );
      expect(await repository.countParkings(), parkingSeeds.length);
      expect(
        await repository.countSpots(),
        parkingSeeds.fold<int>(0, (sum, seed) => sum + seed.totalSpots),
      );
      expect(smartCentral.name, 'Smart Central');
      expect(smartCentral.availableSpots, 30);
      expect(smartCentral.availablePmrSpots, 0);
      expect(smartCentral.availableEvSpots, 4);
      expect(smartCentralSpots, hasLength(50));
      expect(smartCentralSpots.where((spot) => spot.isPmr), hasLength(5));
      expect(
        smartCentralSpots.where((spot) => spot.hasEvCharging),
        hasLength(4),
      );
      expect(existingCityCenter.name, 'Existing City Center');
      expect(profile.maxWalkingDistanceMeters, 1000);
    },
  );

  test(
    'getParkingById reads SQLite by id independently of active search',
    () async {
      final database = await fixture.databaseService.database;
      await database.update(
        'parkings',
        {'is_active': 0},
        where: 'id = ?',
        whereArgs: [1],
      );

      final activeParkings = await fixture.parkingRepository.getActiveParkings(
        arrival: _arrival,
        durationMinutes: 180,
      );
      final parking = await fixture.parkingRepository.getParkingById(
        1,
        arrival: _arrival,
        durationMinutes: 180,
      );
      final missing = await fixture.parkingRepository.getParkingById(
        9999,
        arrival: _arrival,
        durationMinutes: 180,
      );

      expect(activeParkings.any((item) => item.id == 1), isFalse);
      expect(parking?.id, 1);
      expect(missing, isNull);
    },
  );

  test(
    'normal search uses the destination coordinates within 500 meters',
    () async {
      final result = await fixture.searchService.search(_query());

      expect(result.status, ParkingSearchStatus.success);
      expect(result.currentRadiusMeters, 500);
      expect(result.parkings.map((parking) => parking.name), [
        'City Center',
        'Centre Access',
        'Smart Central',
        'Barcelone Recharge',
        'Marine Access',
      ]);
      expect(
        result.parkings.every(
          (parking) => parking.walkingDistanceMeters <= 500,
        ),
        isTrue,
      );
    },
  );

  test('search uses the requested destination coordinates', () async {
    final demoResult = await fixture.searchService.search(_query());
    final arbitraryResult = await fixture.searchService.search(
      _query(destination: const GeoPoint(48.8566, 2.3522)),
    );

    expect(demoResult.parkings, isNotEmpty);
    expect(arbitraryResult.parkings, isEmpty);
  });

  test('mandatory EV search has no result inside 500 meters', () async {
    final database = await fixture.databaseService.database;
    await database.rawUpdate(
      "UPDATE parking_spots SET status = 'occupied' WHERE has_ev_charging = 1",
    );
    final result = await fixture.searchService.search(
      _query(evPreference: EvPreference.always),
    );

    expect(result.parkings, isEmpty);
    expect(result.status, ParkingSearchStatus.noEvAvailable);
    expect(result.alternatives.hasEvEquipment, isTrue);
    expect(result.alternatives.hasUnavailableEvEquipment, isTrue);
  });

  test('expanding to 1000 meters keeps the mandatory EV constraint', () async {
    final result = await fixture.searchService.search(
      _query(radius: 1000, evPreference: EvPreference.always),
    );

    expect(result.status, ParkingSearchStatus.success);
    expect(result.constraints.evPreference, EvPreference.always);
    expect(result.currentRadiusMeters, 1000);
    expect(result.parkings, isNotEmpty);
    expect(
      result.parkings.every((parking) => parking.compatibleSpots > 0),
      isTrue,
    );
  });

  test('PMR search only returns parkings with an available PMR spot', () async {
    final result = await fixture.searchService.search(
      _query(requiresPmr: true),
    );

    expect(result.status, ParkingSearchStatus.success);
    expect(result.parkings.map((parking) => parking.name), [
      'Centre Access',
      'Marine Access',
    ]);
    expect(
      result.parkings.every((parking) => parking.availablePmrSpots > 0),
      isTrue,
    );
  });

  test('combined EV and PMR uses the same compatible spot', () async {
    final result = await fixture.searchService.search(
      _query(
        radius: 1000,
        evPreference: EvPreference.always,
        requiresPmr: true,
      ),
    );

    expect(result.status, ParkingSearchStatus.success);
    for (final parking in result.parkings) {
      final spots = await fixture.parkingRepository.getAvailableSpots(
        parkingId: parking.id,
        arrival: _arrival,
        durationMinutes: 180,
        vehicleType: VehicleType.car,
      );
      expect(
        spots.any((spot) => spot.hasEvCharging && spot.isPmr),
        isTrue,
        reason: parking.name,
      );
    }
  });

  test('reports NO_COMPATIBLE_SPOT when EV and PMR exist separately', () async {
    final database = await fixture.databaseService.database;
    await database.rawUpdate(
      "UPDATE parking_spots SET status = 'occupied' WHERE is_pmr = 1 AND has_ev_charging = 1",
    );
    final result = await fixture.searchService.search(
      _query(radius: 800, evPreference: EvPreference.always, requiresPmr: true),
    );

    expect(result.parkings, isEmpty);
    expect(result.status, ParkingSearchStatus.noCompatibleSpot);
    expect(result.status.code, 'NO_COMPATIBLE_SPOT');
    expect(result.alternatives.availableWithoutEvConstraint, greaterThan(0));
    expect(result.alternatives.availableWithoutPmrConstraint, greaterThan(0));
  });

  test('fully occupied Royal Garage is never returned as available', () async {
    final parkings = await fixture.parkingRepository.getActiveParkings(
      arrival: _arrival,
      durationMinutes: 180,
    );
    final royal = parkings.singleWhere(
      (parking) => parking.name == 'Royal Garage',
    );
    expect(royal.availableSpots, 0);

    final result = await fixture.searchService.search(_query(radius: 2000));
    expect(
      result.parkings.map((parking) => parking.name),
      isNot(contains('Royal Garage')),
    );
  });

  test(
    'reservation selects a compatible spot and updates availability',
    () async {
      final profile = fixture.state.profile.copyWith(
        evPreference: EvPreference.always,
        accessibilityNeeds: true,
      );
      final search = await fixture.searchService.search(
        _query(
          radius: 1000,
          evPreference: EvPreference.always,
          requiresPmr: true,
        ),
      );
      final parking = search.parkings.first;
      final before = parking.availableSpots;

      final reservation = await fixture.reservationRepository.create(
        profile: profile,
        parking: parking,
        arrival: _arrival,
        durationMinutes: 180,
      );
      final selectedSpot = (await fixture.parkingRepository.getAllSpots(
        parking.id,
      )).singleWhere((spot) => spot.id == reservation.spotId);
      expect(selectedSpot.hasEvCharging, isTrue);
      expect(selectedSpot.isPmr, isTrue);

      final refreshed = await fixture.parkingRepository.getParkingById(
        parking.id,
        arrival: _arrival,
        durationMinutes: 180,
      );
      expect(refreshed!.availableSpots, before - 1);
    },
  );

  test('a spot cannot be double-booked for an overlapping interval', () async {
    final parking = (await fixture.parkingRepository.getActiveParkings(
      arrival: _arrival,
      durationMinutes: 180,
    )).singleWhere((parking) => parking.id == 16);
    final first = await fixture.reservationRepository.create(
      profile: fixture.state.profile.copyWith(accessibilityNeeds: false),
      parking: parking,
      arrival: _arrival,
      durationMinutes: 180,
    );

    await expectLater(
      fixture.reservationRepository.create(
        profile: fixture.state.profile.copyWith(accessibilityNeeds: false),
        parking: parking,
        arrival: _arrival.add(const Duration(minutes: 30)),
        durationMinutes: 60,
        preferredSpotId: first.spotId,
      ),
      throwsStateError,
    );
  });

  test('demo and approximate distances remain distinct and coherent', () async {
    final city = (await fixture.parkingRepository.getParkingById(
      1,
      arrival: _arrival,
      durationMinutes: 180,
    ))!;
    final service = DistanceService();
    final demo = service.calculate(
      currentPosition: DistanceService.demoCurrentPosition,
      destination: DistanceService.demoDestination,
      parking: city,
    );
    expect(demo.drivingDistanceMeters, 3200);
    expect(demo.walkingDistanceMeters, 100);
    expect(demo.drivingDurationSeconds, greaterThan(0));
    expect(demo.walkingDurationSeconds, greaterThan(0));
    expect(demo.isEstimated, isFalse);

    final estimated = service.calculate(
      currentPosition: const GeoPoint(36.75, 10.1),
      destination: const GeoPoint(36.85, 10.2),
      parking: city,
    );
    expect(estimated.isEstimated, isTrue);
    expect(
      estimated.drivingDistanceMeters,
      isNot(equals(demo.drivingDistanceMeters)),
    );
  });

  test('search never mutates the persistent user profile', () async {
    final before = await fixture.profileRepository.load(1);
    await fixture.searchService.search(
      _query(radius: 1000, evPreference: EvPreference.always, ignoreEv: true),
    );
    final after = await fixture.profileRepository.load(1);

    expect(after.evPreference, before.evPreference);
    expect(after.accessibilityNeeds, before.accessibilityNeeds);
    expect(after.maxWalkingDistanceMeters, before.maxWalkingDistanceMeters);
  });

  test(
    'profile and reservations persist after closing and reopening SQLite',
    () async {
      sqfliteFfiInit();
      final tempDirectory = await Directory.systemTemp.createTemp(
        'smart_parking_sqlite_',
      );
      final databasePath = '${tempDirectory.path}/persistence.db';

      final firstDatabase = DatabaseService(
        factory: databaseFactoryFfiNoIsolate,
        databasePath: databasePath,
      );
      final firstProfiles = UserProfileRepository(firstDatabase);
      final firstParkings = ParkingRepository(firstDatabase);
      final firstReservations = ReservationRepository(firstDatabase);
      await firstDatabase.initialize();
      final profile = (await firstProfiles.load(
        1,
      )).copyWith(vehicleType: VehicleType.van, maxWalkingDistanceMeters: 1000);
      await firstProfiles.save(profile);
      final parking = (await firstParkings.getActiveParkings(
        arrival: _arrival,
        durationMinutes: 60,
      )).singleWhere((parking) => parking.id == 16);
      await firstReservations.create(
        profile: profile.copyWith(
          vehicleType: VehicleType.car,
          accessibilityNeeds: false,
        ),
        parking: parking,
        arrival: _arrival,
        durationMinutes: 60,
      );
      await firstDatabase.close();

      final reopenedDatabase = DatabaseService(
        factory: databaseFactoryFfiNoIsolate,
        databasePath: databasePath,
      );
      final reopenedProfile = await UserProfileRepository(
        reopenedDatabase,
      ).load(1);
      final reopenedReservations = await ReservationRepository(
        reopenedDatabase,
      ).getForUser(1);
      expect(reopenedProfile.vehicleType, VehicleType.van);
      expect(reopenedProfile.maxWalkingDistanceMeters, 1000);
      expect(reopenedReservations, hasLength(1));
      expect(
        await ParkingRepository(reopenedDatabase).countParkings(),
        parkingSeeds.length,
      );
      await reopenedDatabase.close();
      await tempDirectory.delete(recursive: true);
    },
  );
}
