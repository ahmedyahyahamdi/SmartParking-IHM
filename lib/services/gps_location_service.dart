import 'dart:async';

import 'package:geolocator/geolocator.dart';

import '../models/geo_point.dart';

Future<bool> openSystemLocationSettings() => Geolocator.openLocationSettings();

enum GpsStatus {
  checking,
  active,
  simulatedOff,
  permissionDenied,
  permissionDeniedForever,
  serviceDisabled,
  unavailable,
}

class GpsPositionData {
  const GpsPositionData({
    required this.point,
    required this.accuracyMeters,
    required this.speedMetersPerSecond,
    required this.timestamp,
  });

  final GeoPoint point;
  final double? accuracyMeters;
  final double? speedMetersPerSecond;
  final DateTime timestamp;
}

class GpsLocationEvent {
  const GpsLocationEvent.status(this.status) : position = null;

  const GpsLocationEvent.position(this.position) : status = GpsStatus.active;

  final GpsStatus status;
  final GpsPositionData? position;
}

abstract interface class GpsLocationSource {
  Stream<GpsLocationEvent> get events;

  Future<void> start();

  Future<void> stop();

  Future<void> close();
}

enum GpsPermissionState { granted, denied, deniedForever }

enum GpsSystemServiceStatus { enabled, disabled }

abstract interface class GpsPlatform {
  Future<bool> isLocationServiceEnabled();

  Future<GpsPermissionState> checkPermission();

  Future<GpsPermissionState> requestPermission();

  Stream<GpsSystemServiceStatus> get serviceStatusStream;

  Stream<GpsPositionData> get positionStream;
}

class GeolocatorGpsPlatform implements GpsPlatform {
  const GeolocatorGpsPlatform();

  @override
  Future<bool> isLocationServiceEnabled() =>
      Geolocator.isLocationServiceEnabled();

  @override
  Future<GpsPermissionState> checkPermission() async =>
      _mapPermission(await Geolocator.checkPermission());

  @override
  Future<GpsPermissionState> requestPermission() async =>
      _mapPermission(await Geolocator.requestPermission());

  @override
  Stream<GpsSystemServiceStatus> get serviceStatusStream =>
      Geolocator.getServiceStatusStream().map(
        (status) => status == ServiceStatus.enabled
            ? GpsSystemServiceStatus.enabled
            : GpsSystemServiceStatus.disabled,
      );

  @override
  Stream<GpsPositionData> get positionStream {
    const settings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 0,
    );
    return Geolocator.getPositionStream(locationSettings: settings).map(
      (position) => GpsPositionData(
        point: GeoPoint(position.latitude, position.longitude),
        accuracyMeters: _nonNegativeOrNull(position.accuracy),
        speedMetersPerSecond: _nonNegativeOrNull(position.speed),
        timestamp: position.timestamp,
      ),
    );
  }

  static GpsPermissionState _mapPermission(LocationPermission permission) =>
      switch (permission) {
        LocationPermission.always ||
        LocationPermission.whileInUse => GpsPermissionState.granted,
        LocationPermission.deniedForever => GpsPermissionState.deniedForever,
        LocationPermission.denied ||
        LocationPermission.unableToDetermine => GpsPermissionState.denied,
      };

  static double? _nonNegativeOrNull(double value) =>
      value.isFinite && value >= 0 ? value : null;
}

class GpsLocationService implements GpsLocationSource {
  GpsLocationService({GpsPlatform platform = const GeolocatorGpsPlatform()})
    : _platform = platform;

  final GpsPlatform _platform;
  final StreamController<GpsLocationEvent> _eventsController =
      StreamController<GpsLocationEvent>.broadcast(sync: true);

  StreamSubscription<GpsSystemServiceStatus>? _serviceStatusSubscription;
  StreamSubscription<GpsPositionData>? _positionSubscription;
  bool _requested = false;
  bool _connecting = false;
  bool _closed = false;
  int _generation = 0;

  @override
  Stream<GpsLocationEvent> get events => _eventsController.stream;

  @override
  Future<void> start() async {
    if (_closed) return;
    if (_requested && _positionSubscription != null) return;

    _requested = true;
    final generation = ++_generation;
    _emit(const GpsLocationEvent.status(GpsStatus.checking));
    await _listenForServiceChanges(generation);
    await _connect(generation);
  }

  Future<void> _listenForServiceChanges(int generation) async {
    await _serviceStatusSubscription?.cancel();
    if (!_isCurrent(generation)) return;

    try {
      _serviceStatusSubscription = _platform.serviceStatusStream.listen(
        (status) {
          if (!_isCurrent(generation)) return;
          if (status == GpsSystemServiceStatus.disabled) {
            unawaited(_stopPositions());
            _emit(const GpsLocationEvent.status(GpsStatus.serviceDisabled));
          } else {
            unawaited(_connect(generation));
          }
        },
        onError: (Object _) {
          if (_isCurrent(generation)) {
            _emit(const GpsLocationEvent.status(GpsStatus.unavailable));
          }
        },
      );
    } on Object {
      if (_isCurrent(generation)) {
        _emit(const GpsLocationEvent.status(GpsStatus.unavailable));
      }
    }
  }

  Future<void> _connect(int generation) async {
    if (!_isCurrent(generation) || _connecting) return;
    _connecting = true;
    try {
      final serviceEnabled = await _platform.isLocationServiceEnabled();
      if (!_isCurrent(generation)) return;
      if (!serviceEnabled) {
        await _stopPositions();
        _emit(const GpsLocationEvent.status(GpsStatus.serviceDisabled));
        return;
      }

      var permission = await _platform.checkPermission();
      if (!_isCurrent(generation)) return;
      if (permission == GpsPermissionState.denied) {
        permission = await _platform.requestPermission();
      }
      if (!_isCurrent(generation)) return;

      switch (permission) {
        case GpsPermissionState.denied:
          _emit(const GpsLocationEvent.status(GpsStatus.permissionDenied));
          return;
        case GpsPermissionState.deniedForever:
          _emit(
            const GpsLocationEvent.status(GpsStatus.permissionDeniedForever),
          );
          return;
        case GpsPermissionState.granted:
          break;
      }

      await _stopPositions();
      if (!_isCurrent(generation)) return;
      _positionSubscription = _platform.positionStream.listen(
        (position) => _handlePosition(position, generation),
        onError: (Object error) => _handlePositionError(error, generation),
        onDone: () {
          if (_isCurrent(generation)) {
            _positionSubscription = null;
            _emit(const GpsLocationEvent.status(GpsStatus.unavailable));
          }
        },
      );
    } on Object {
      if (_isCurrent(generation)) {
        _emit(const GpsLocationEvent.status(GpsStatus.unavailable));
      }
    } finally {
      _connecting = false;
    }
  }

  void _handlePosition(GpsPositionData position, int generation) {
    if (!_isCurrent(generation)) return;
    final point = position.point;
    final valid =
        point.latitude.isFinite &&
        point.longitude.isFinite &&
        point.latitude >= -90 &&
        point.latitude <= 90 &&
        point.longitude >= -180 &&
        point.longitude <= 180;
    if (!valid) {
      _emit(const GpsLocationEvent.status(GpsStatus.unavailable));
      return;
    }
    _emit(GpsLocationEvent.position(position));
  }

  void _handlePositionError(Object error, int generation) {
    if (!_isCurrent(generation)) return;
    _positionSubscription = null;
    _emit(
      GpsLocationEvent.status(
        error is LocationServiceDisabledException
            ? GpsStatus.serviceDisabled
            : GpsStatus.unavailable,
      ),
    );
  }

  Future<void> _stopPositions() async {
    final subscription = _positionSubscription;
    _positionSubscription = null;
    await subscription?.cancel();
  }

  bool _isCurrent(int generation) =>
      !_closed && _requested && generation == _generation;

  void _emit(GpsLocationEvent event) {
    if (!_closed) _eventsController.add(event);
  }

  @override
  Future<void> stop() async {
    if (_closed) return;
    _requested = false;
    _generation++;
    _connecting = false;
    final serviceSubscription = _serviceStatusSubscription;
    _serviceStatusSubscription = null;
    await serviceSubscription?.cancel();
    await _stopPositions();
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    await stop();
    _closed = true;
    await _eventsController.close();
  }
}
