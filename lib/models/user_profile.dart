enum VehicleType { car, motorcycle, van }

enum EvPreference { always, ifAvailable, never }

enum AppearanceMode { system, light, dark }

const supportedLanguageCodes = <String>{'en', 'fr'};

String normalizedLanguageCode(String value) {
  final normalized = value.trim().toLowerCase();
  return normalized == 'fr' || normalized.startsWith('fran') ? 'fr' : 'en';
}

extension EvPreferenceValue on EvPreference {
  String get dbValue => switch (this) {
    EvPreference.ifAvailable => 'if_available',
    _ => name,
  };
}

EvPreference evPreferenceFromDb(String value) => switch (value) {
  'always' => EvPreference.always,
  'never' => EvPreference.never,
  _ => EvPreference.ifAvailable,
};

class UserProfile {
  const UserProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.vehicleType,
    required this.evPreference,
    required this.accessibilityNeeds,
    required this.maxWalkingDistanceMeters,
    required this.notificationsEnabled,
    this.appearanceMode = AppearanceMode.system,
    required this.batterySavingMode,
    required this.language,
  });

  factory UserProfile.defaults() => const UserProfile(
    id: 1,
    name: 'Alex Carter',
    email: 'alex.carter@smartparking.app',
    vehicleType: VehicleType.car,
    evPreference: EvPreference.ifAvailable,
    accessibilityNeeds: true,
    maxWalkingDistanceMeters: 500,
    notificationsEnabled: true,
    appearanceMode: AppearanceMode.system,
    batterySavingMode: false,
    language: 'en',
  );

  final int id;
  final String name;
  final String email;
  final VehicleType vehicleType;
  final EvPreference evPreference;
  final bool accessibilityNeeds;
  final int maxWalkingDistanceMeters;
  final bool notificationsEnabled;
  final AppearanceMode appearanceMode;
  final bool batterySavingMode;
  final String language;

  UserProfile copyWith({
    String? name,
    String? email,
    VehicleType? vehicleType,
    EvPreference? evPreference,
    bool? accessibilityNeeds,
    int? maxWalkingDistanceMeters,
    bool? notificationsEnabled,
    AppearanceMode? appearanceMode,
    bool? batterySavingMode,
    String? language,
  }) => UserProfile(
    id: id,
    name: name ?? this.name,
    email: email ?? this.email,
    vehicleType: vehicleType ?? this.vehicleType,
    evPreference: evPreference ?? this.evPreference,
    accessibilityNeeds: accessibilityNeeds ?? this.accessibilityNeeds,
    maxWalkingDistanceMeters:
        maxWalkingDistanceMeters ?? this.maxWalkingDistanceMeters,
    notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
    appearanceMode: appearanceMode ?? this.appearanceMode,
    batterySavingMode: batterySavingMode ?? this.batterySavingMode,
    language: normalizedLanguageCode(language ?? this.language),
  );
}
