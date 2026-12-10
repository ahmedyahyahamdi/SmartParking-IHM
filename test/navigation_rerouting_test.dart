import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_parking/core/theme/app_theme.dart';
import 'package:smart_parking/models/geo_point.dart';
import 'package:smart_parking/models/parking.dart';
import 'package:smart_parking/models/reservation.dart';
import 'package:smart_parking/providers/app_state.dart';
import 'package:smart_parking/screens/navigation/navigation_screen.dart';
import 'package:smart_parking/services/gps_location_service.dart';
import 'package:smart_parking/services/route_deviation_service.dart';
import 'package:smart_parking/services/routing_service.dart';
import 'package:smart_parking/widgets/navigation_map.dart';

import 'test_database.dart';

void main() {
  setUpAll(() async {
    final loader = FontLoader('Roboto')
      ..addFont(rootBundle.load('assets/fonts/Roboto-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Roboto-Medium.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Roboto-Bold.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Roboto-Black.ttf'));
    await loader.load();
  });

  testWidgets(
    'confirms a driving deviation, prevents concurrent requests and applies the new route',
    (tester) async {
      await _configureView(tester);
      final gps = _FakeGpsLocationSource();
      final fixture = await createTestFixture(gpsLocationSource: gps);
      addTearDown(fixture.dispose);
      await fixture.state.updateProfile(
        fixture.state.profile.copyWith(accessibilityNeeds: false),
      );
      await fixture.state.setGpsEnabled(true);

      var requests = 0;
      final costings = <String>[];
      final rerouteGate = Completer<void>();
      final service = RoutingService(
        client: MockClient((request) async {
          requests++;
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          costings.add(body['costing'] as String);
          if (requests == 3) await rerouteGate.future;
          return _routeResponse(
            body,
            instruction: requests > 2
                ? 'Use the recalculated driving route'
                : null,
          );
        }),
        minimumRequestInterval: Duration.zero,
      );
      final parking = fixture.state.parkings.first;
      await _pumpNavigation(
        tester,
        state: fixture.state,
        parking: parking,
        routingService: service,
      );
      expect(requests, 2);

      final start = DateTime.utc(2026, 12, 3, 12);
      _send(
        gps,
        const GeoPoint(36.8055, 10.1900),
        start.subtract(const Duration(seconds: 1)),
        accuracy: 100,
      );
      await tester.pump();
      expect(requests, 2);
      expect(
        find.text(
          'GPS accuracy is insufficient — tracking temporarily paused.',
        ),
        findsOneWidget,
      );

      _send(gps, const GeoPoint(36.8055, 10.18125), start);
      await tester.pump();
      for (var index = 0; index < 3; index++) {
        _send(
          gps,
          GeoPoint(36.8054 - index * .0001, 10.1900 + index * .0001),
          start.add(Duration(seconds: index + 1)),
        );
        await tester.pump();
      }
      await tester.pump();

      expect(requests, 3);
      expect(
        find.byKey(const Key('navigationState-rerouting')),
        findsOneWidget,
      );
      _send(
        gps,
        const GeoPoint(36.80515, 10.19025),
        start.add(const Duration(seconds: 5)),
      );
      await tester.pump();
      expect(requests, 3);

      rerouteGate.complete();
      await tester.pumpAndSettle();
      expect(requests, 3);
      expect(costings.last, 'auto');
      expect(
        find.byKey(const Key('navigationState-routeUpdated')),
        findsOneWidget,
      );
      expect(find.text('Use the recalculated driving route'), findsOneWidget);
      final map = tester.widget<NavigationMap>(find.byType(NavigationMap));
      expect(map.currentPosition.latitude, closeTo(36.80515, .000001));
      expect(map.currentPosition.longitude, closeTo(10.19025, .000001));
    },
  );

  testWidgets(
    'keeps the old route offline and retries automatically after cooldown',
    (tester) async {
      await _configureView(tester);
      final gps = _FakeGpsLocationSource();
      final fixture = await createTestFixture(gpsLocationSource: gps);
      addTearDown(fixture.dispose);
      await fixture.state.updateProfile(
        fixture.state.profile.copyWith(accessibilityNeeds: false),
      );
      await fixture.state.setGpsEnabled(true);

      var requests = 0;
      var offline = false;
      final service = RoutingService(
        client: MockClient((request) async {
          requests++;
          if (offline && requests >= 3) {
            throw http.ClientException('offline');
          }
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          return _routeResponse(
            body,
            instruction: requests > 3 ? 'Recovered route' : null,
          );
        }),
        retryDelay: Duration.zero,
        minimumRequestInterval: Duration.zero,
      );
      await _pumpNavigation(
        tester,
        state: fixture.state,
        parking: fixture.state.parkings.first,
        routingService: service,
        deviationService: RouteDeviationService(
          minimumAutomaticRerouteInterval: const Duration(seconds: 15),
        ),
      );
      offline = true;
      final start = DateTime.utc(2026, 12, 3, 13);
      for (var index = 0; index < 3; index++) {
        _send(
          gps,
          GeoPoint(36.81 + index * .0001, 10.19 + index * .0001),
          start.add(Duration(seconds: index)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(requests, 4);
      expect(
        find.byKey(const Key('navigationState-reroutingFailed')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('retryReroutingButton')), findsOneWidget);
      expect(find.byType(NavigationMap), findsOneWidget);

      _send(
        gps,
        const GeoPoint(36.8104, 10.1904),
        start.add(const Duration(seconds: 8)),
      );
      await tester.pumpAndSettle();
      expect(requests, 4);

      offline = false;
      _send(
        gps,
        const GeoPoint(36.8105, 10.1905),
        start.add(const Duration(seconds: 20)),
      );
      await tester.pumpAndSettle();
      expect(requests, 5);
      expect(find.text('Recovered route'), findsOneWidget);
      expect(
        find.byKey(const Key('navigationState-routeUpdated')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'ignores an obsolete response after GPS loss and reroutes after recovery',
    (tester) async {
      await _configureView(tester);
      final gps = _FakeGpsLocationSource();
      final fixture = await createTestFixture(gpsLocationSource: gps);
      addTearDown(fixture.dispose);
      await fixture.state.updateProfile(
        fixture.state.profile.copyWith(accessibilityNeeds: false),
      );
      await fixture.state.setGpsEnabled(true);

      var requests = 0;
      final obsoleteGate = Completer<void>();
      addTearDown(() {
        if (!obsoleteGate.isCompleted) obsoleteGate.complete();
      });
      final service = RoutingService(
        client: MockClient((request) async {
          requests++;
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          if (requests == 3) await obsoleteGate.future;
          return _routeResponse(
            body,
            instruction: requests == 3
                ? 'Obsolete route'
                : requests > 3
                ? 'Fresh route after GPS recovery'
                : null,
          );
        }),
        minimumRequestInterval: Duration.zero,
      );
      await _pumpNavigation(
        tester,
        state: fixture.state,
        parking: fixture.state.parkings.first,
        routingService: service,
      );

      final start = DateTime.utc(2026, 12, 3, 13, 30);
      for (var index = 0; index < 3; index++) {
        _send(
          gps,
          GeoPoint(36.81 + index * .0001, 10.19 + index * .0001),
          start.add(Duration(seconds: index)),
        );
        await tester.pump();
      }
      for (var index = 0; index < 12 && requests < 3; index++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(requests, 3);
      gps.add(const GpsLocationEvent.status(GpsStatus.unavailable));
      await tester.pump();
      obsoleteGate.complete();
      await _pumpFrames(tester);
      expect(find.text('Obsolete route'), findsNothing);
      expect(
        find.byKey(const Key('navigationState-gpsUnavailable')),
        findsOneWidget,
      );

      for (var index = 0; index < 3; index++) {
        _send(
          gps,
          GeoPoint(36.811 + index * .0001, 10.191 + index * .0001),
          start.add(Duration(seconds: 20 + index)),
        );
        await tester.pump();
      }
      await _pumpFrames(tester);
      expect(requests, 4);
      expect(find.text('Fresh route after GPS recovery'), findsOneWidget);
    },
  );

  testWidgets('reroutes only the pedestrian phase after parking', (
    tester,
  ) async {
    await _configureView(tester);
    final gps = _FakeGpsLocationSource();
    final fixture = await createTestFixture(gpsLocationSource: gps);
    addTearDown(fixture.dispose);
    await fixture.state.updateProfile(
      fixture.state.profile.copyWith(accessibilityNeeds: false),
    );
    await fixture.state.setGpsEnabled(true);

    var requests = 0;
    final costings = <String>[];
    final service = RoutingService(
      client: MockClient((request) async {
        requests++;
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        costings.add(body['costing'] as String);
        return _routeResponse(
          body,
          instruction: requests > 2 ? 'Recalculated walking route' : null,
        );
      }),
      minimumRequestInterval: Duration.zero,
    );
    final parking = fixture.state.parkings[1];
    final reservation = await fixture.state.confirmReservation(
      parking: parking,
      arrival: DateTime(2027, 1, 25, 10),
      durationHours: 2,
    );
    await _pumpNavigation(
      tester,
      state: fixture.state,
      parking: parking,
      routingService: service,
      reservation: reservation,
    );
    _send(
      gps,
      GeoPoint(parking.latitude, parking.longitude),
      DateTime.utc(2026, 12, 3, 13, 59),
      speed: 0,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmParkingArrivalButton')));
    await tester.pumpAndSettle();

    final start = DateTime.utc(2026, 12, 3, 14);
    for (var index = 0; index < 3; index++) {
      _send(
        gps,
        GeoPoint(36.798 + index * .0001, 10.19 + index * .0001),
        start.add(Duration(seconds: index)),
        speed: 1.2,
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(requests, 3);
    expect(costings, ['auto', 'pedestrian', 'pedestrian']);
    expect(find.text('Recalculated walking route'), findsOneWidget);
  });
}

Future<void> _configureView(WidgetTester tester) async {
  tester.view
    ..physicalSize = const Size(900, 1700)
    ..devicePixelRatio = 1;
  addTearDown(() {
    tester.view
      ..resetPhysicalSize()
      ..resetDevicePixelRatio();
  });
}

Future<void> _pumpFrames(WidgetTester tester) async {
  for (var index = 0; index < 12; index++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _pumpNavigation(
  WidgetTester tester, {
  required AppState state,
  required Parking parking,
  required RoutingService routingService,
  RouteDeviationService? deviationService,
  Reservation? reservation,
}) async {
  reservation ??= Reservation(
    id: 301,
    userId: state.profile.id,
    spotId: 1,
    parkingId: parking.id,
    parkingName: parking.name,
    address: parking.address,
    arrival: DateTime(2027, 1, 25, 10),
    durationMinutes: 120,
    spotNumber: 'A-01',
    totalPrice: parking.pricePerHour * 2,
    status: ReservationStatus.confirmed,
    createdAt: DateTime(2026, 12, 3),
  );
  await tester.pumpWidget(
    AppScope(
      notifier: state,
      child: MaterialApp(
        theme: AppTheme.light,
        home: NavigationScreen(
          parking: parking,
          reservation: reservation,
          routingService: routingService,
          routeDeviationService: deviationService,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

http.Response _routeResponse(Map<String, dynamic> body, {String? instruction}) {
  final locations = body['locations'] as List<dynamic>;
  final origin = locations.first as Map<String, dynamic>;
  final destination = locations.last as Map<String, dynamic>;
  final walking = body['costing'] == 'pedestrian';
  final points = [
    GeoPoint(
      (origin['lat'] as num).toDouble(),
      (origin['lon'] as num).toDouble(),
    ),
    GeoPoint(
      (destination['lat'] as num).toDouble(),
      (destination['lon'] as num).toDouble(),
    ),
  ];
  return http.Response(
    jsonEncode({
      'trip': {
        'summary': {'length': walking ? .8 : 1.6, 'time': walking ? 600 : 360},
        'legs': [
          {
            'shape': _encodePolyline6(points),
            'maneuvers': [
              {
                'instruction':
                    instruction ??
                    (walking ? 'Walk toward destination' : 'Drive to parking'),
                'length': walking ? .8 : 1.6,
                'time': walking ? 600 : 360,
                'type': 8,
                'begin_shape_index': 0,
                'end_shape_index': 1,
              },
            ],
          },
        ],
      },
    }),
    200,
  );
}

void _send(
  _FakeGpsLocationSource gps,
  GeoPoint point,
  DateTime timestamp, {
  double speed = 6,
  double accuracy = 3,
}) {
  gps.add(
    GpsLocationEvent.position(
      GpsPositionData(
        point: point,
        accuracyMeters: accuracy,
        speedMetersPerSecond: speed,
        timestamp: timestamp,
      ),
    ),
  );
}

String _encodePolyline6(List<GeoPoint> points) {
  var lastLatitude = 0;
  var lastLongitude = 0;
  final encoded = StringBuffer();

  void encodeValue(int value) {
    var shifted = value < 0 ? ~(value << 1) : value << 1;
    while (shifted >= 0x20) {
      encoded.writeCharCode((0x20 | (shifted & 0x1f)) + 63);
      shifted >>= 5;
    }
    encoded.writeCharCode(shifted + 63);
  }

  for (final point in points) {
    final latitude = (point.latitude * 1000000).round();
    final longitude = (point.longitude * 1000000).round();
    encodeValue(latitude - lastLatitude);
    encodeValue(longitude - lastLongitude);
    lastLatitude = latitude;
    lastLongitude = longitude;
  }
  return encoded.toString();
}

class _FakeGpsLocationSource implements GpsLocationSource {
  final _controller = StreamController<GpsLocationEvent>.broadcast(sync: true);

  @override
  Stream<GpsLocationEvent> get events => _controller.stream;

  void add(GpsLocationEvent event) => _controller.add(event);

  @override
  Future<void> start() async {
    add(const GpsLocationEvent.status(GpsStatus.checking));
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> close() => _controller.close();
}
