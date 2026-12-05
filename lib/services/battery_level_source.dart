import 'package:battery_plus/battery_plus.dart';

/// Abstraction kept deliberately small so battery behaviour can be simulated
/// in widget tests and on emulators without replacing application state.
abstract interface class BatteryLevelSource {
  Future<int> readLevel();

  Stream<void> get changes;
}

class BatteryPlusLevelSource implements BatteryLevelSource {
  BatteryPlusLevelSource({Battery? battery}) : _battery = battery ?? Battery();

  final Battery _battery;

  @override
  Future<int> readLevel() => _battery.batteryLevel;

  @override
  Stream<void> get changes => _battery.onBatteryStateChanged.map((_) {});
}
