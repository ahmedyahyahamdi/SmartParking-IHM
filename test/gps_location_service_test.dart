import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_parking/models/geo_point.dart';
import 'package:smart_parking/services/gps_location_service.dart';

void main() {
  group('GpsLocationService', () {
    late _FakeGpsPlatform platform;
    late GpsLocationService service;
    late StreamSubscription<GpsLocationEvent> subscription;
    late List<GpsLocationEvent> events;

    setUp(() {
      platform = _FakeGpsPlatform();
      service = GpsLocationService(platform: platform);
      events = [];
      subscription = service.events.listen(events.add);
    });

    tearDown(() async {
      await subscription.cancel();
      await service.close();
      await platform.close();
    });

    test('forwards valid positions and stops listening on demand', () async {
      await service.start();
      expect(platform.positionController.hasListener, isTrue);

      final timestamp = DateTime.utc(2026, 11, 29, 12, 30, 45);
      platform.positionController.add(
        GpsPositionData(
          point: const GeoPoint(36.812345, 10.176543),
          accuracyMeters: 4.5,
          speedMetersPerSecond: 2.25,
          timestamp: timestamp,
        ),
      );

      final update = events.last;
      expect(update.status, GpsStatus.active);
      expect(update.position!.point.latitude, 36.812345);
      expect(update.position!.point.longitude, 10.176543);
      expect(update.position!.accuracyMeters, 4.5);
      expect(update.position!.speedMetersPerSecond, 2.25);
      expect(update.position!.timestamp, timestamp);

      final eventCount = events.length;
      await service.stop();
      expect(platform.positionController.hasListener, isFalse);
      platform.positionController.add(
        GpsPositionData(
          point: const GeoPoint(35, 9),
          accuracyMeters: 1,
          speedMetersPerSecond: 1,
          timestamp: timestamp.add(const Duration(seconds: 1)),
        ),
      );
      expect(events, hasLength(eventCount));
    });

    test(
      'reports a denied foreground permission without subscribing',
      () async {
        platform
          ..checkedPermission = GpsPermissionState.denied
          ..requestedPermission = GpsPermissionState.denied;

        await service.start();

        expect(
          events.map((event) => event.status),
          contains(GpsStatus.checking),
        );
        expect(events.last.status, GpsStatus.permissionDenied);
        expect(platform.requestPermissionCalls, 1);
        expect(platform.positionController.hasListener, isFalse);
      },
    );

    test('reports a permanently denied permission', () async {
      platform.checkedPermission = GpsPermissionState.deniedForever;

      await service.start();

      expect(events.last.status, GpsStatus.permissionDeniedForever);
      expect(platform.requestPermissionCalls, 0);
      expect(platform.positionController.hasListener, isFalse);
    });

    test(
      'reports disabled Android location services without crashing',
      () async {
        platform.serviceEnabled = false;

        await service.start();

        expect(events.last.status, GpsStatus.serviceDisabled);
        expect(platform.positionController.hasListener, isFalse);
      },
    );

    test(
      'rejects invalid coordinates and preserves a safe event stream',
      () async {
        await service.start();
        platform.positionController.add(
          GpsPositionData(
            point: const GeoPoint(120, 10),
            accuracyMeters: 5,
            speedMetersPerSecond: 0,
            timestamp: DateTime.utc(2026, 11, 29),
          ),
        );

        expect(events.last.status, GpsStatus.unavailable);
        expect(events.last.position, isNull);
      },
    );
  });
}

class _FakeGpsPlatform implements GpsPlatform {
  bool serviceEnabled = true;
  GpsPermissionState checkedPermission = GpsPermissionState.granted;
  GpsPermissionState requestedPermission = GpsPermissionState.granted;
  int requestPermissionCalls = 0;

  final serviceStatusController =
      StreamController<GpsSystemServiceStatus>.broadcast(sync: true);
  final positionController = StreamController<GpsPositionData>.broadcast(
    sync: true,
  );

  @override
  Future<GpsPermissionState> checkPermission() async => checkedPermission;

  @override
  Future<bool> isLocationServiceEnabled() async => serviceEnabled;

  @override
  Stream<GpsPositionData> get positionStream => positionController.stream;

  @override
  Future<GpsPermissionState> requestPermission() async {
    requestPermissionCalls++;
    return requestedPermission;
  }

  @override
  Stream<GpsSystemServiceStatus> get serviceStatusStream =>
      serviceStatusController.stream;

  Future<void> close() async {
    await serviceStatusController.close();
    await positionController.close();
  }
}
