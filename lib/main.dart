import 'dart:async';

import 'package:flutter/material.dart';

import 'app.dart';
import 'providers/app_state.dart';
import 'repositories/parking_repository.dart';
import 'repositories/reservation_repository.dart';
import 'repositories/user_profile_repository.dart';
import 'services/battery_level_source.dart';
import 'services/database_service.dart';
import 'services/distance_service.dart';
import 'services/parking_search_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final databaseService = DatabaseService();
  await databaseService.initialize();
  final parkingRepository = ParkingRepository(databaseService);
  final state = AppState(
    parkingRepository: parkingRepository,
    profileRepository: UserProfileRepository(databaseService),
    reservationRepository: ReservationRepository(databaseService),
    searchService: ParkingSearchService(
      parkingRepository: parkingRepository,
      distanceService: DistanceService(),
    ),
    batteryLevelSource: BatteryPlusLevelSource(),
  );
  await state.initialize();
  runApp(
    AppScope(
      notifier: state,
      child: SmartParkingApp(state: state),
    ),
  );
  unawaited(state.setGpsEnabled(true));
}
