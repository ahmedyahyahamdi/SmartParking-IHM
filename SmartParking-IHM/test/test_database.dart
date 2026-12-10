import 'dart:async';

import 'package:smart_parking/providers/app_state.dart';
import 'package:smart_parking/repositories/parking_repository.dart';
import 'package:smart_parking/repositories/reservation_repository.dart';
import 'package:smart_parking/repositories/user_profile_repository.dart';
import 'package:smart_parking/services/battery_level_source.dart';
import 'package:smart_parking/services/database_service.dart';
import 'package:smart_parking/services/distance_service.dart';
import 'package:smart_parking/services/gps_location_service.dart';
import 'package:smart_parking/services/parking_search_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class TestFixture {
  TestFixture({
    required this.databaseService,
    required this.parkingRepository,
    required this.profileRepository,
    required this.reservationRepository,
    required this.searchService,
    required this.state,
  });

  final DatabaseService databaseService;
  final ParkingRepository parkingRepository;
  final UserProfileRepository profileRepository;
  final ReservationRepository reservationRepository;
  final ParkingSearchService searchService;
  final AppState state;

  Future<AppState> createAdditionalState() async {
    final additional = AppState(
      parkingRepository: parkingRepository,
      profileRepository: profileRepository,
      reservationRepository: reservationRepository,
      searchService: searchService,
    );
    await additional.initialize();
    return additional;
  }

  Future<void> dispose() async {
    await state.closeBatteryMonitoring();
    await state.closeLocation();
    await databaseService.close();
  }
}

Future<TestFixture> createTestFixture({
  GpsLocationSource? gpsLocationSource,
  BatteryLevelSource? batteryLevelSource,
  Duration batteryRefreshInterval = const Duration(minutes: 1),
}) async {
  sqfliteFfiInit();
  final databaseService = DatabaseService(
    factory: databaseFactoryFfiNoIsolate,
    databasePath: inMemoryDatabasePath,
  );
  await databaseService.initialize();
  final parkingRepository = ParkingRepository(databaseService);
  final profileRepository = UserProfileRepository(databaseService);
  final reservationRepository = ReservationRepository(databaseService);
  final searchService = ParkingSearchService(
    parkingRepository: parkingRepository,
    distanceService: DistanceService(),
  );
  final testLocationSource =
      gpsLocationSource ?? _UnavailableTestLocationSource();
  final state = AppState(
    parkingRepository: parkingRepository,
    profileRepository: profileRepository,
    reservationRepository: reservationRepository,
    searchService: searchService,
    gpsLocationSource: testLocationSource,
    batteryLevelSource: batteryLevelSource,
    batteryRefreshInterval: batteryRefreshInterval,
  );
  await state.initialize();
  return TestFixture(
    databaseService: databaseService,
    parkingRepository: parkingRepository,
    profileRepository: profileRepository,
    reservationRepository: reservationRepository,
    searchService: searchService,
    state: state,
  );
}

class _UnavailableTestLocationSource implements GpsLocationSource {
  final _events = StreamController<GpsLocationEvent>.broadcast(sync: true);

  @override
  Stream<GpsLocationEvent> get events => _events.stream;

  @override
  Future<void> start() async {
    _events.add(const GpsLocationEvent.status(GpsStatus.unavailable));
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> close() => _events.close();
}
