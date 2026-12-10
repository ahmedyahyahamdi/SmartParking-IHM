import '../models/user_profile.dart';
import '../services/database_service.dart';

class UserProfileRepository {
  UserProfileRepository(this._databaseService);

  final DatabaseService _databaseService;

  Future<UserProfile> load(int id) async {
    final db = await _databaseService.database;
    final rows = await db.query(
      'user_profiles',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return UserProfile.defaults();
    final row = rows.first;
    return UserProfile(
      id: row['id']! as int,
      name: row['name']! as String,
      email: row['email']! as String,
      vehicleType: VehicleType.values.byName(row['vehicle_type']! as String),
      evPreference: evPreferenceFromDb(row['ev_preference']! as String),
      accessibilityNeeds: row['requires_pmr'] == 1,
      maxWalkingDistanceMeters: row['max_walking_distance_meters']! as int,
      notificationsEnabled: row['notifications_enabled'] == 1,
      appearanceMode: AppearanceMode.values.firstWhere(
        (mode) => mode.name == row['appearance_mode'],
        orElse: () => AppearanceMode.system,
      ),
      batterySavingMode: row['battery_saving_mode'] == 1,
      language: normalizedLanguageCode(row['language']! as String),
    );
  }

  Future<void> save(UserProfile profile) async {
    final db = await _databaseService.database;
    await db.update(
      'user_profiles',
      {
        'name': profile.name,
        'email': profile.email,
        'vehicle_type': profile.vehicleType.name,
        'ev_preference': profile.evPreference.dbValue,
        'requires_pmr': profile.accessibilityNeeds ? 1 : 0,
        'max_walking_distance_meters': profile.maxWalkingDistanceMeters,
        'notifications_enabled': profile.notificationsEnabled ? 1 : 0,
        'appearance_mode': profile.appearanceMode.name,
        'battery_saving_mode': profile.batterySavingMode ? 1 : 0,
        'language': normalizedLanguageCode(profile.language),
      },
      where: 'id = ?',
      whereArgs: [profile.id],
    );
  }
}
