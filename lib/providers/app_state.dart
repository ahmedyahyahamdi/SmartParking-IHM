import 'dart:async';

import 'package:flutter/material.dart';

import '../models/geo_point.dart';
import '../models/parking.dart';
import '../models/parking_search.dart';
import '../models/reservation.dart';
import '../models/user_profile.dart';
import '../repositories/parking_repository.dart';
import '../repositories/reservation_repository.dart';
import '../repositories/user_profile_repository.dart';
import '../services/battery_level_source.dart';
import '../services/distance_service.dart';
import '../services/gps_location_service.dart';
import '../services/parking_search_service.dart';
import '../services/simulated_location_service.dart';

enum ParkingFilter { closest, cheapest, ev, accessible }

class AppState extends ChangeNotifier {
  AppState({
    required ParkingRepository parkingRepository,
    required UserProfileRepository profileRepository,
    required ReservationRepository reservationRepository,
    required ParkingSearchService searchService,
    GpsLocationSource? gpsLocationSource,
    BatteryLevelSource? batteryLevelSource,
    Duration batteryRefreshInterval = const Duration(minutes: 1),
  }) : _parkingRepository = parkingRepository,
       _profileRepository = profileRepository,
       _reservationRepository = reservationRepository,
       _searchService = searchService,
       _gpsLocationSource = gpsLocationSource ?? GpsLocationService(),
       _batteryLevelSource = batteryLevelSource,
       _batteryRefreshInterval = batteryRefreshInterval;

  final ParkingRepository _parkingRepository;
  final UserProfileRepository _profileRepository;
  final ReservationRepository _reservationRepository;
  final ParkingSearchService _searchService;
  final GpsLocationSource _gpsLocationSource;
  final BatteryLevelSource? _batteryLevelSource;
  final Duration _batteryRefreshInterval;

  UserProfile profile = UserProfile.defaults();
  List<Parking> parkings = [];
  List<Parking> exploreParkings = [];
  List<Reservation> reservations = [];
  final Map<int, Parking?> _reservationParkings = {};
  ParkingSearchResult? lastSearchResult;
  ParkingFilter filter = ParkingFilter.closest;
  ParkingFilter? exploreFilter;
  int selectedTab = 0;
  String destination = '';
  bool isSearching = false;
  bool _manualBatterySavingActive = false;
  int? _realBatteryLevel;
  int? _simulatedBatteryLevel;
  bool _lowBatterySuggestionDismissed = false;
  bool _automaticBatterySavingNoticePending = false;
  bool _batteryMonitoringStarted = false;
  int _nextBatteryReadId = 0;
  int _lastAppliedBatteryReadId = 0;
  bool _gpsEnabled = true;
  bool _locationAvailable = false;
  bool _initialized = false;
  bool _locationClosed = false;
  bool _activateExploreClosestWhenLocationAvailable = false;
  int _gpsGeneration = 0;
  int _exploreRefreshGeneration = 0;
  GpsStatus _gpsStatus = GpsStatus.unavailable;
  GeoPoint? _lastGpsPosition;
  double? _gpsAccuracyMeters;
  double? _gpsSpeedMetersPerSecond;
  DateTime? _lastGpsPositionAt;
  StreamSubscription<GpsLocationEvent>? _gpsEventSubscription;
  StreamSubscription<void>? _batteryChangeSubscription;
  Timer? _batteryRefreshTimer;

  int? get batteryLevel => _simulatedBatteryLevel ?? _realBatteryLevel;
  bool get isBatteryLevelSimulated => _simulatedBatteryLevel != null;
  bool get batteryCritical => switch (batteryLevel) {
    final level? => level < 5,
    null => false,
  };
  bool get batterySavingForced => switch (batteryLevel) {
    final level? => level < 10,
    null => false,
  };
  bool get manualBatterySavingActive => _manualBatterySavingActive;
  bool get batterySavingActive =>
      _manualBatterySavingActive || batterySavingForced;
  bool get shouldSuggestBatterySaving {
    final level = batteryLevel;
    return level != null &&
        level >= 10 &&
        level < 15 &&
        !batterySavingActive &&
        !_lowBatterySuggestionDismissed;
  }

  bool get automaticBatterySavingNoticePending =>
      _automaticBatterySavingNoticePending;
  String get languageCode => normalizedLanguageCode(profile.language);
  bool get gpsEnabled => _gpsEnabled;
  bool get locationAvailable => _locationAvailable;
  GpsStatus get gpsStatus => _gpsStatus;
  GeoPoint? get lastGpsPosition => _lastGpsPosition;
  double? get gpsAccuracyMeters => _gpsAccuracyMeters;
  double? get gpsSpeedMetersPerSecond => _gpsSpeedMetersPerSecond;
  DateTime? get lastGpsPositionAt => _lastGpsPositionAt;
  bool get exploreClosestPending =>
      _activateExploreClosestWhenLocationAvailable;
  GeoPoint get effectiveCurrentPosition =>
      _gpsEnabled && _locationAvailable && _lastGpsPosition != null
      ? _lastGpsPosition!
      : DistanceService.demoCurrentPosition;

  Future<void> setBatterySavingMode(bool value) async {
    if (!value && batterySavingForced) return;
    if (_manualBatterySavingActive == value) return;

    _manualBatterySavingActive = value;
    profile = profile.copyWith(batterySavingMode: value);
    notifyListeners();
    await _profileRepository.save(profile);
  }

  void acceptLowBatterySuggestion() {
    _lowBatterySuggestionDismissed = true;
    unawaited(setBatterySavingMode(true));
  }

  void dismissLowBatterySuggestion() {
    if (_lowBatterySuggestionDismissed) return;
    _lowBatterySuggestionDismissed = true;
    notifyListeners();
  }

  void consumeAutomaticBatterySavingNotice() {
    _automaticBatterySavingNoticePending = false;
  }

  /// Overrides the device reading while non-null. This keeps low-battery
  /// scenarios deterministic on emulators and in automated tests.
  void setSimulatedBatteryLevel(int? level) {
    if (level != null && (level < 0 || level > 100)) {
      throw RangeError.range(level, 0, 100, 'level');
    }
    _invalidatePendingBatteryReads();
    final previous = batteryLevel;
    _simulatedBatteryLevel = level;
    final current = batteryLevel;
    if (current != null) {
      _applyBatteryTransition(previous, current);
    } else {
      notifyListeners();
      unawaited(refreshBatteryLevel());
    }
  }

  Future<void> startBatteryMonitoring() async {
    final source = _batteryLevelSource;
    if (source == null || _batteryMonitoringStarted) return;
    _batteryMonitoringStarted = true;
    _batteryChangeSubscription = source.changes.listen(
      (_) => unawaited(refreshBatteryLevel()),
      onError: (Object _) {},
    );
    _batteryRefreshTimer = Timer.periodic(
      _batteryRefreshInterval,
      (_) => unawaited(refreshBatteryLevel()),
    );
    await refreshBatteryLevel();
  }

  Future<void> refreshBatteryLevel() async {
    final source = _batteryLevelSource;
    if (source == null || _simulatedBatteryLevel != null) return;
    final readId = ++_nextBatteryReadId;
    try {
      final level = (await source.readLevel()).clamp(0, 100);
      if (_simulatedBatteryLevel != null ||
          readId < _lastAppliedBatteryReadId) {
        return;
      }
      _lastAppliedBatteryReadId = readId;
      final previous = batteryLevel;
      _realBatteryLevel = level;
      _applyBatteryTransition(previous, batteryLevel!);
    } on Object {
      // A temporarily unavailable platform channel must not block the app.
      // The lifecycle and periodic checks will retry automatically.
    }
  }

  Future<void> closeBatteryMonitoring() async {
    _invalidatePendingBatteryReads();
    _batteryRefreshTimer?.cancel();
    _batteryRefreshTimer = null;
    final subscription = _batteryChangeSubscription;
    _batteryChangeSubscription = null;
    await subscription?.cancel();
    _batteryMonitoringStarted = false;
  }

  void _invalidatePendingBatteryReads() {
    _lastAppliedBatteryReadId = ++_nextBatteryReadId;
  }

  void _applyBatteryTransition(int? previous, int current) {
    if (previous == current) return;
    final wasForced = previous != null && previous < 10;
    final isForced = current < 10;
    final isSuggestionRange = current >= 10 && current < 15;

    if (!isSuggestionRange) {
      _lowBatterySuggestionDismissed = false;
    } else if (previous == null || previous < 10 || previous >= 15) {
      _lowBatterySuggestionDismissed = false;
    }

    if (!wasForced && isForced && !_manualBatterySavingActive) {
      _automaticBatterySavingNoticePending = true;
    }
    notifyListeners();
  }

  Future<void> setGpsEnabled(bool enabled) async {
    if (_locationClosed) return;

    if (!enabled) {
      _gpsGeneration++;
      _gpsEnabled = false;
      _locationAvailable = false;
      _gpsStatus = GpsStatus.simulatedOff;
      notifyListeners();

      final subscription = _gpsEventSubscription;
      _gpsEventSubscription = null;
      await subscription?.cancel();
      await _gpsLocationSource.stop();
      return;
    }

    if (_gpsEnabled && _gpsEventSubscription != null) return;

    _gpsEnabled = true;
    _locationAvailable = false;
    _gpsStatus = GpsStatus.checking;
    notifyListeners();

    final generation = ++_gpsGeneration;
    final previousSubscription = _gpsEventSubscription;
    _gpsEventSubscription = null;
    await previousSubscription?.cancel();
    if (!_isCurrentGpsSession(generation)) return;

    _gpsEventSubscription = _gpsLocationSource.events.listen(
      (event) {
        if (_isCurrentGpsSession(generation)) _handleGpsEvent(event);
      },
      onError: (Object _) {
        if (_isCurrentGpsSession(generation)) {
          _locationAvailable = false;
          _gpsStatus = GpsStatus.unavailable;
          notifyListeners();
        }
      },
    );

    try {
      await _gpsLocationSource.start();
    } on Object {
      if (_isCurrentGpsSession(generation)) {
        _locationAvailable = false;
        _gpsStatus = GpsStatus.unavailable;
        notifyListeners();
      }
    }
  }

  bool _isCurrentGpsSession(int generation) =>
      !_locationClosed && _gpsEnabled && generation == _gpsGeneration;

  void _handleGpsEvent(GpsLocationEvent event) {
    final position = event.position;
    _gpsStatus = event.status;
    _locationAvailable = position != null && event.status == GpsStatus.active;
    if (position != null) {
      _lastGpsPosition = position.point;
      _gpsAccuracyMeters = position.accuracyMeters;
      _gpsSpeedMetersPerSecond = position.speedMetersPerSecond;
      _lastGpsPositionAt = position.timestamp;
      if (_initialized) {
        _searchQuery = _searchQuery.copyWith(currentPosition: position.point);
        _recalculateExploreDistances(position.point);
        _refreshSearchDistances();
        _refreshReservationParkingDistances();
      }
      if (_activateExploreClosestWhenLocationAvailable) {
        _activateExploreClosestWhenLocationAvailable = false;
        exploreFilter = ParkingFilter.closest;
      }
    } else if (exploreFilter == ParkingFilter.closest) {
      exploreFilter = null;
    }
    notifyListeners();
  }

  Future<void> closeLocation() async {
    if (_locationClosed) return;
    _locationClosed = true;
    _gpsGeneration++;
    final subscription = _gpsEventSubscription;
    _gpsEventSubscription = null;
    await subscription?.cancel();
    await _gpsLocationSource.close();
  }

  late ParkingSearchQuery _searchQuery;

  Future<void> initialize() async {
    profile = await _profileRepository.load(1);
    _manualBatterySavingActive = profile.batterySavingMode;
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    _searchQuery = ParkingSearchQuery(
      currentPosition: effectiveCurrentPosition,
      destination: DistanceService.demoDestination,
      vehicleType: profile.vehicleType,
      evPreference: profile.evPreference,
      requiresPmr: profile.accessibilityNeeds,
      maxWalkingDistanceMeters: profile.maxWalkingDistanceMeters,
      arrival: DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 10),
      durationMinutes: 180,
    );
    _initialized = true;
    await _refreshReservations();
    await refreshExploreParkings(notify: false);
    await _performSearch(notify: false);
    await startBatteryMonitoring();
  }

  Parking? parkingForReservation(Reservation reservation) =>
      _reservationParkings[reservation.id];

  List<Parking> get filteredParkings {
    Iterable<Parking> result = parkings;
    switch (filter) {
      case ParkingFilter.closest:
        result = result.toList()
          ..sort(
            (a, b) =>
                a.walkingDistanceMeters.compareTo(b.walkingDistanceMeters),
          );
      case ParkingFilter.cheapest:
        result = result.toList()
          ..sort((a, b) => a.pricePerHour.compareTo(b.pricePerHour));
      case ParkingFilter.ev:
        result = result.where((parking) => parking.availableEvSpots > 0);
      case ParkingFilter.accessible:
        result = result.where((parking) => parking.availablePmrSpots > 0);
    }
    return result.toList();
  }

  List<Parking> get filteredExploreParkings {
    Iterable<Parking> result = exploreParkings;
    switch (exploreFilter) {
      case ParkingFilter.closest:
        if (_locationAvailable) {
          result = result.toList()
            ..sort(
              (a, b) =>
                  a.walkingDistanceMeters.compareTo(b.walkingDistanceMeters),
            );
        }
      case ParkingFilter.cheapest:
        result = result.toList()
          ..sort((a, b) => a.pricePerHour.compareTo(b.pricePerHour));
      case ParkingFilter.ev:
        result = result.where((parking) => parking.availableEvSpots > 0);
      case ParkingFilter.accessible:
        result = result.where((parking) => parking.availablePmrSpots > 0);
      case null:
        break;
    }
    return result.toList(growable: false);
  }

  Parking? get recommendedParking {
    if (parkings.isEmpty) return null;
    final sorted = List<Parking>.of(parkings)
      ..sort((a, b) {
        if (profile.evPreference == EvPreference.ifAvailable) {
          final ev = (b.compatibleEvSpots > 0 ? 1 : 0).compareTo(
            a.compatibleEvSpots > 0 ? 1 : 0,
          );
          if (ev != 0) return ev;
        }
        return a.walkingDistanceMeters.compareTo(b.walkingDistanceMeters);
      });
    return sorted.first;
  }

  GeoPoint get destinationPosition => _searchQuery.destination;

  int get currentSearchRadius =>
      lastSearchResult?.currentRadiusMeters ?? profile.maxWalkingDistanceMeters;

  Future<void> searchDestination(
    String value, {
    GeoPoint? currentPosition,
    GeoPoint? destinationPosition,
  }) async {
    destination = value.trim();
    _searchQuery = _searchQuery.copyWith(
      currentPosition: currentPosition ?? effectiveCurrentPosition,
      destination:
          destinationPosition ??
          const SimulatedLocationService().resolveDestination(value) ??
          DistanceService.demoDestination,
      maxWalkingDistanceMeters: profile.maxWalkingDistanceMeters,
      ignoreEvForThisSearch: false,
    );
    await _performSearch();
  }

  Future<void> expandSearch(int radiusMeters) async {
    _searchQuery = _searchQuery.copyWith(
      maxWalkingDistanceMeters: radiusMeters,
    );
    await _performSearch();
  }

  Future<void> searchWithoutEvForThisSearch() async {
    _searchQuery = _searchQuery.copyWith(ignoreEvForThisSearch: true);
    await _performSearch();
  }

  void setFilter(ParkingFilter value) {
    filter = value;
    notifyListeners();
  }

  void toggleExploreFilter(ParkingFilter value) {
    if (value == ParkingFilter.closest && !_locationAvailable) return;
    _activateExploreClosestWhenLocationAvailable = false;
    exploreFilter = exploreFilter == value ? null : value;
    notifyListeners();
  }

  void clearExploreFilter() {
    if (exploreFilter == null &&
        !_activateExploreClosestWhenLocationAvailable) {
      return;
    }
    exploreFilter = null;
    _activateExploreClosestWhenLocationAvailable = false;
    notifyListeners();
  }

  Future<void> requestExploreClosestAndOpenSettings() async {
    exploreFilter = null;
    _activateExploreClosestWhenLocationAvailable = true;
    notifyListeners();

    await setGpsEnabled(true);
    if (_locationAvailable) return;
    try {
      await openSystemLocationSettings();
    } on Object {
      // Some desktop/test platforms do not expose location settings.
    }
  }

  void cancelExploreClosestRequest() {
    clearExploreFilter();
  }

  Future<void> refreshExploreParkings({bool notify = true}) async {
    final generation = ++_exploreRefreshGeneration;
    final now = DateTime.now();
    final loaded = await _parkingRepository.getActiveParkings(
      arrival: now,
      durationMinutes: 1,
    );
    if (generation != _exploreRefreshGeneration || _locationClosed) return;

    final currentPosition = _locationAvailable ? _lastGpsPosition : null;
    exploreParkings = currentPosition == null
        ? loaded
        : loaded
              .map(
                (parking) => _searchService.withDistanceFromCurrentPosition(
                  parking,
                  currentPosition,
                ),
              )
              .toList(growable: false);
    if (notify) notifyListeners();
  }

  void _recalculateExploreDistances(GeoPoint currentPosition) {
    exploreParkings = exploreParkings
        .map(
          (parking) => _searchService.withDistanceFromCurrentPosition(
            parking,
            currentPosition,
          ),
        )
        .toList(growable: false);
  }

  Future<void> handleAppResumed() async {
    await refreshBatteryLevel();
    if (_gpsEnabled) {
      if (_gpsEventSubscription == null) {
        await setGpsEnabled(true);
      } else {
        try {
          await _gpsLocationSource.start();
        } on Object {
          _gpsStatus = GpsStatus.unavailable;
          _locationAvailable = false;
          if (exploreFilter == ParkingFilter.closest) exploreFilter = null;
          notifyListeners();
        }
      }
    }
    await refreshExploreParkings();
  }

  void setTab(int value) {
    selectedTab = value;
    notifyListeners();
    if (value == 1) unawaited(refreshExploreParkings());
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    if (profile.notificationsEnabled == enabled) return;
    profile = profile.copyWith(notificationsEnabled: enabled);
    notifyListeners();
    await _profileRepository.save(profile);
  }

  Future<void> updateProfile(UserProfile value) async {
    profile = value;
    _manualBatterySavingActive = value.batterySavingMode;
    await _profileRepository.save(profile);
    _searchQuery = ParkingSearchQuery(
      currentPosition: _searchQuery.currentPosition,
      destination: _searchQuery.destination,
      vehicleType: profile.vehicleType,
      evPreference: profile.evPreference,
      requiresPmr: profile.accessibilityNeeds,
      maxWalkingDistanceMeters: profile.maxWalkingDistanceMeters,
      arrival: _searchQuery.arrival,
      durationMinutes: _searchQuery.durationMinutes,
      sort: _searchQuery.sort,
    );
    await _performSearch();
  }

  Future<void> setAppearanceMode(AppearanceMode mode) async {
    if (profile.appearanceMode == mode) return;
    profile = profile.copyWith(appearanceMode: mode);
    notifyListeners();
    await _profileRepository.save(profile);
  }

  Future<void> setLanguage(String languageCode) async {
    final normalized = normalizedLanguageCode(languageCode);
    if (normalized == this.languageCode) return;
    profile = profile.copyWith(language: normalized);
    notifyListeners();
    await _profileRepository.save(profile);
  }

  Future<Reservation> confirmReservation({
    required Parking parking,
    required DateTime arrival,
    required int durationHours,
    bool includeSearchDestination = true,
  }) async {
    final hasDestination = includeSearchDestination && destination.isNotEmpty;
    final reservation = await _reservationRepository.create(
      profile: profile,
      parking: parking,
      arrival: arrival,
      durationMinutes: durationHours * 60,
      ignoreEvForThisReservation:
          includeSearchDestination && _searchQuery.ignoreEvForThisSearch,
      destinationPosition: hasDestination ? _searchQuery.destination : null,
      destinationName: hasDestination ? destination : null,
    );
    _searchQuery = ParkingSearchQuery(
      currentPosition: _searchQuery.currentPosition,
      destination: _searchQuery.destination,
      vehicleType: profile.vehicleType,
      evPreference: profile.evPreference,
      requiresPmr: profile.accessibilityNeeds,
      maxWalkingDistanceMeters: _searchQuery.maxWalkingDistanceMeters,
      arrival: arrival,
      durationMinutes: durationHours * 60,
      sort: _searchQuery.sort,
      ignoreEvForThisSearch: _searchQuery.ignoreEvForThisSearch,
    );
    await _refreshReservations();
    await _performSearch();
    await refreshExploreParkings();
    return reservation;
  }

  Future<void> markParked(
    int reservationId, {
    double arrivalThresholdMeters = 15,
  }) async {
    final reservation = reservations
        .where((item) => item.id == reservationId)
        .firstOrNull;
    final parking = reservation == null
        ? null
        : _reservationParkings[reservation.id];
    final point = lastGpsPosition;
    if (reservation == null ||
        reservation.status != ReservationStatus.confirmed ||
        parking == null ||
        !gpsEnabled ||
        !locationAvailable ||
        point == null ||
        !arrivalThresholdMeters.isFinite ||
        arrivalThresholdMeters <= 0 ||
        DistanceService().distanceMetersBetween(
              point,
              GeoPoint(parking.latitude, parking.longitude),
            ) >
            arrivalThresholdMeters) {
      throw StateError('Parking arrival has not been confirmed by GPS.');
    }
    await _reservationRepository.markParked(reservationId);
    await _refreshReservations();
    await _performSearch();
    await refreshExploreParkings();
  }

  Future<void> cancelReservation(int reservationId) async {
    await _reservationRepository.cancel(reservationId);
    await _refreshReservations();
    await _performSearch();
    await refreshExploreParkings();
  }

  Future<void> _performSearch({bool notify = true}) async {
    isSearching = true;
    if (notify) notifyListeners();
    lastSearchResult = await _searchService.search(_searchQuery);
    _refreshSearchDistances();
    _refreshReservationParkingDistances();
    isSearching = false;
    if (notify) notifyListeners();
  }

  void _refreshSearchDistances() {
    final result = lastSearchResult;
    if (result == null) return;
    lastSearchResult = result.withParkings(
      result.parkings
          .map(
            (parking) =>
                _searchService.withDistanceMetrics(parking, _searchQuery),
          )
          .toList(growable: false),
    );
    parkings = lastSearchResult!.parkings;
  }

  Future<void> _refreshReservations() async {
    final loadedReservations = await _reservationRepository.getForUser(
      profile.id,
    );
    final loadedParkings = <int, Parking?>{};
    for (final reservation in loadedReservations) {
      final parking = await _parkingRepository.getParkingById(
        reservation.parkingId,
        arrival: reservation.arrival,
        durationMinutes: reservation.durationMinutes,
      );
      loadedParkings[reservation.id] = parking == null
          ? null
          : _searchService.withDistanceMetrics(parking, _searchQuery);
    }
    reservations = loadedReservations;
    _reservationParkings
      ..clear()
      ..addAll(loadedParkings);
  }

  void _refreshReservationParkingDistances() {
    for (final entry in _reservationParkings.entries.toList()) {
      final parking = entry.value;
      if (parking != null) {
        _reservationParkings[entry.key] = _searchService.withDistanceMetrics(
          parking,
          _searchQuery,
        );
      }
    }
  }

  Future<int> databaseParkingCount() => _parkingRepository.countParkings();

  Future<int> databaseSpotCount() => _parkingRepository.countSpots();

  @override
  void dispose() {
    unawaited(closeLocation());
    unawaited(closeBatteryMonitoring());
    super.dispose();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState notifier, required super.child})
    : super(notifier: notifier);

  static AppState of(BuildContext context, {bool listen = true}) {
    if (listen) {
      return context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
    }
    return context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
  }
}
