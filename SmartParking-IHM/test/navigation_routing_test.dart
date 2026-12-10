import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_parking/core/theme/app_theme.dart';
import 'package:smart_parking/models/geo_point.dart';
import 'package:smart_parking/models/reservation.dart';
import 'package:smart_parking/providers/app_state.dart';
import 'package:smart_parking/screens/navigation/navigation_screen.dart';
import 'package:smart_parking/services/gps_location_service.dart';
import 'package:smart_parking/services/routing_service.dart';
import 'package:smart_parking/widgets/navigation_map.dart';

import 'test_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final loader = FontLoader('Roboto')
      ..addFont(rootBundle.load('assets/fonts/Roboto-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Roboto-Medium.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Roboto-Bold.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Roboto-Black.ttf'));
    await loader.load();
  });

  testWidgets(
    'shows both Valhalla routes and does not recalculate on GPS updates',
    (tester) async {
      tester.view
        ..physicalSize = const Size(900, 1700)
        ..devicePixelRatio = 1;
      addTearDown(() {
        tester.view
          ..resetPhysicalSize()
          ..resetDevicePixelRatio();
      });

      final gps = _FakeGpsLocationSource();
      final fixture = await createTestFixture(gpsLocationSource: gps);
      addTearDown(fixture.dispose);
      final state = fixture.state;
      await state.updateProfile(
        state.profile.copyWith(accessibilityNeeds: false),
      );
      await state.setGpsEnabled(true);

      var requests = 0;
      var offline = false;
      final service = RoutingService(
        client: MockClient((request) async {
          requests++;
          if (offline) throw http.ClientException('offline');
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final walking = body['costing'] == 'pedestrian';
          return http.Response(
            jsonEncode({
              'trip': {
                'summary': {
                  'length': walking ? .4 : 2.5,
                  'time': walking ? 240 : 300,
                },
                'legs': [
                  {
                    'shape': walking
                        ? _encodePolyline6(const [
                            GeoPoint(36.8010, 10.1810),
                            GeoPoint(36.8008, 10.1801),
                          ])
                        : _encodePolyline6(const [
                            GeoPoint(36.8065, 10.1815),
                            GeoPoint(36.8010, 10.1810),
                          ]),
                    'maneuvers': [
                      {
                        'instruction': walking
                            ? 'Walk south toward the destination'
                            : 'Drive south toward the parking',
                        'length': walking ? .4 : 2.5,
                        'time': walking ? 240 : 300,
                        'type': walking ? 8 : 10,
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
        }),
        retryDelay: Duration.zero,
        minimumRequestInterval: Duration.zero,
      );
      final parking = state.parkings.first;
      final reservation = Reservation(
        id: 91,
        userId: state.profile.id,
        spotId: 1,
        parkingId: parking.id,
        parkingName: parking.name,
        address: parking.address,
        arrival: DateTime(2027, 1, 25, 10),
        durationMinutes: 180,
        spotNumber: 'A-01',
        totalPrice: parking.pricePerHour * 3,
        status: ReservationStatus.confirmed,
        createdAt: DateTime(2026, 11, 29),
      );

      await tester.pumpWidget(
        AppScope(
          notifier: state,
          child: MaterialApp(
            theme: AppTheme.light,
            home: NavigationScreen(
              parking: parking,
              reservation: reservation,
              routingService: service,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(requests, 2);
      expect(find.text('2.5 km'), findsOneWidget);
      expect(find.text('5 min'), findsOneWidget);
      expect(find.text('Driving'), findsOneWidget);
      expect(find.text('Drive south toward the parking'), findsOneWidget);
      expect(find.textContaining('external Valhalla service'), findsOneWidget);

      final drivingLayer = tester.widget<PolylineLayer>(
        find.byType(PolylineLayer),
      );
      expect(drivingLayer.polylines, hasLength(2));
      expect(drivingLayer.polylines.last.strokeWidth, 7);
      expect(drivingLayer.polylines.last.pattern.segments, isNull);
      expect(drivingLayer.polylines.first.pattern.segments, [12, 8]);

      gps.add(
        GpsLocationEvent.position(
          GpsPositionData(
            point: const GeoPoint(36.805, 10.18136),
            accuracyMeters: 3,
            speedMetersPerSecond: 5,
            timestamp: DateTime(2026, 12, 2, 12),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(requests, 2);
      expect(find.byKey(const Key('trackingStatus')), findsOneWidget);
      expect(
        tester.widget<PolylineLayer>(find.byType(PolylineLayer)).polylines,
        hasLength(3),
      );

      tester
          .widget<NavigationMap>(find.byType(NavigationMap))
          .onNetworkUnavailable
          ?.call();
      await tester.pump();
      expect(find.byKey(const Key('cachedRouteNotice')), findsOneWidget);
      offline = true;
      await tester.ensureVisible(find.byKey(const Key('retryRoutesButton')));
      await tester.tap(find.byKey(const Key('retryRoutesButton')));
      await tester.pumpAndSettle();
      expect(requests, 6);
      expect(find.byKey(const Key('cachedRouteNotice')), findsOneWidget);
      expect(
        tester.widget<PolylineLayer>(find.byType(PolylineLayer)).polylines,
        hasLength(3),
      );

      await tester.ensureVisible(find.byKey(const Key('arrivedButton')));
      await tester.tap(find.byKey(const Key('arrivedButton')));
      await tester.pumpAndSettle();

      expect(find.text('400 m'), findsOneWidget);
      expect(find.text('4 min'), findsOneWidget);
      expect(find.text('Walking'), findsOneWidget);
      expect(find.text('Walk south toward the destination'), findsOneWidget);
      final walkingLayer = tester.widget<PolylineLayer>(
        find.byType(PolylineLayer),
      );
      expect(walkingLayer.polylines.last.strokeWidth, 7);
      expect(walkingLayer.polylines.last.pattern.segments, [12, 8]);
      expect(requests, 6);

      gps.add(
        GpsLocationEvent.position(
          GpsPositionData(
            point: const GeoPoint(36.8008, 10.1801),
            accuracyMeters: 3,
            speedMetersPerSecond: 1,
            timestamp: DateTime(2026, 12, 2, 12, 5),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Destination nearby'), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirmDetectedArrivalButton')));
      await tester.pumpAndSettle();
      expect(find.text('Destination Reached'), findsOneWidget);
      expect(requests, 6);
    },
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
