import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_parking/core/theme/app_theme.dart';
import 'package:smart_parking/models/geo_point.dart';
import 'package:smart_parking/models/navigation_route.dart';
import 'package:smart_parking/models/reservation.dart';
import 'package:smart_parking/providers/app_state.dart';
import 'package:smart_parking/screens/navigation/navigation_screen.dart';
import 'package:smart_parking/services/distance_service.dart';
import 'package:smart_parking/services/gps_location_service.dart';
import 'package:smart_parking/services/navigation_voice_guidance_service.dart';
import 'package:smart_parking/services/routing_service.dart';
import 'package:smart_parking/widgets/navigation_map.dart';

import 'test_database.dart';

void main() {
  test('voice guidance avoids excessive repeats and supports replay', () async {
    final engine = _RecordingSpeechEngine();
    final service = NavigationVoiceGuidanceService(engine: engine);
    addTearDown(service.dispose);

    await service.updateConfiguration(
      active: true,
      enabled: true,
      languageCode: 'en-US',
    );
    service.announceInstruction(
      instructionIndex: 0,
      instruction: 'Turn right',
      distanceMeters: 210,
      aheadMessage: (instruction, meters) => 'In $meters m, $instruction',
      nowMessage: (instruction) => '$instruction now',
    );
    await _flushSpeech();
    expect(engine.messages, ['In 200 m, Turn right']);

    service.announceInstruction(
      instructionIndex: 0,
      instruction: 'Turn right',
      distanceMeters: 205,
      aheadMessage: (instruction, meters) => 'In $meters m, $instruction',
      nowMessage: (instruction) => '$instruction now',
    );
    await _flushSpeech();
    expect(engine.messages, hasLength(1));

    service.announceInstruction(
      instructionIndex: 0,
      instruction: 'Turn right',
      distanceMeters: 65,
      aheadMessage: (instruction, meters) => 'In $meters m, $instruction',
      nowMessage: (instruction) => '$instruction now',
    );
    await _flushSpeech();
    service.announceInstruction(
      instructionIndex: 0,
      instruction: 'Turn right',
      distanceMeters: 15,
      aheadMessage: (instruction, meters) => 'In $meters m, $instruction',
      nowMessage: (instruction) => '$instruction now',
    );
    await _flushSpeech();
    expect(engine.messages, [
      'In 200 m, Turn right',
      'In 50 m, Turn right',
      'Turn right now',
    ]);

    expect(await service.repeatLast(), isTrue);
    expect(engine.messages.last, 'Turn right now');
    expect(engine.messages, hasLength(4));

    await service.updateConfiguration(
      active: true,
      enabled: false,
      languageCode: 'en-US',
    );
    service.announceStatus(statusKey: 'reroute', message: 'Recalculating');
    await _flushSpeech();
    expect(engine.messages, hasLength(4));
    expect(engine.stopCount, greaterThan(0));

    await service.updateConfiguration(
      active: true,
      enabled: true,
      languageCode: 'fr-FR',
    );
    service.announceStatus(
      statusKey: 'rerouting',
      message: 'Vous avez quitté votre itinéraire. Recalcul en cours.',
    );
    await _flushSpeech();
    service.announceStatus(
      statusKey: 'rerouting',
      message: 'Vous avez quitté votre itinéraire. Recalcul en cours.',
    );
    await _flushSpeech();
    expect(engine.messages, hasLength(5));
    expect(engine.messages.last, contains('Recalcul en cours'));
    expect(engine.languages.last, 'fr-FR');
  });

  testWidgets(
    'power saving swaps the live map without restarting route progress',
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

      final speechEngine = _RecordingSpeechEngine();
      final voiceService = NavigationVoiceGuidanceService(engine: speechEngine);
      final routingService = _FakeRoutingService();
      final parking = state.parkings.first;
      final reservation = Reservation(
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
        createdAt: DateTime(2026, 12, 5),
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
              voiceGuidanceService: voiceService,
            ),
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(routingService.requests, 2);
      expect(find.byType(NavigationMap), findsOneWidget);

      final origin = DistanceService.demoCurrentPosition;
      gps.add(
        GpsLocationEvent.position(
          GpsPositionData(
            point: GeoPoint(
              (origin.latitude + parking.latitude) / 2,
              (origin.longitude + parking.longitude) / 2,
            ),
            accuracyMeters: 3,
            speedMetersPerSecond: 6,
            timestamp: DateTime(2026, 12, 5, 12),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      final progressBefore = _visibleProgressText(tester);

      await state.setBatterySavingMode(true);
      await _pumpFrames(tester);
      await tester.pump();
      expect(find.byType(NavigationMap), findsNothing);
      expect(
        find.byKey(const Key('powerSavingNavigationPanel')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('powerSavingDirectionIcon')), findsOneWidget);
      expect(find.text(parking.name), findsWidgets);
      expect(_visibleProgressText(tester), progressBefore);
      expect(routingService.requests, 2);
      expect(speechEngine.messages, isNotEmpty);

      final spokenBeforeReplay = speechEngine.messages.length;
      await tester.tap(find.byKey(const Key('repeatVoiceInstructionButton')));
      await tester.pump();
      await tester.pump();
      expect(speechEngine.messages, hasLength(spokenBeforeReplay + 1));

      await tester.tap(find.byKey(const Key('toggleVoiceGuidanceButton')));
      await tester.pump();
      final spokenWhileMuted = speechEngine.messages.length;
      gps.add(
        GpsLocationEvent.position(
          GpsPositionData(
            point: GeoPoint(
              origin.latitude * .25 + parking.latitude * .75,
              origin.longitude * .25 + parking.longitude * .75,
            ),
            accuracyMeters: 3,
            speedMetersPerSecond: 5,
            timestamp: DateTime(2026, 12, 5, 12, 1),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(speechEngine.messages, hasLength(spokenWhileMuted));

      final progressAfterGps = _visibleProgressText(tester);
      await state.setBatterySavingMode(false);
      await _pumpFrames(tester);
      expect(find.byType(NavigationMap), findsOneWidget);
      expect(find.byKey(const Key('powerSavingNavigationPanel')), findsNothing);
      expect(_visibleProgressText(tester), progressAfterGps);
      expect(routingService.requests, 2);
    },
  );
}

Future<void> _flushSpeech() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

Future<void> _pumpFrames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 250));
}

String _visibleProgressText(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .map((text) => text.data)
    .whereType<String>()
    .firstWhere((text) => RegExp(r'^\d+%$').hasMatch(text));

class _RecordingSpeechEngine implements NavigationSpeechEngine {
  final List<String> messages = [];
  final List<String> languages = [];
  int stopCount = 0;

  @override
  Future<void> configure(String languageCode) async {
    languages.add(languageCode);
  }

  @override
  Future<void> dispose() async {
    stopCount++;
  }

  @override
  Future<void> speak(String message) async {
    messages.add(message);
  }

  @override
  Future<void> stop() async {
    stopCount++;
  }
}

class _FakeGpsLocationSource implements GpsLocationSource {
  final _controller = StreamController<GpsLocationEvent>.broadcast(sync: true);

  @override
  Stream<GpsLocationEvent> get events => _controller.stream;

  void add(GpsLocationEvent event) => _controller.add(event);

  @override
  Future<void> start() async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> close() => _controller.close();
}

class _FakeRoutingService extends RoutingService {
  _FakeRoutingService()
    : super(
        client: MockClient((_) async => http.Response('{}', 500)),
        retryDelay: Duration.zero,
        minimumRequestInterval: Duration.zero,
      );

  int requests = 0;

  @override
  Future<NavigationRoute> getRoute({
    required GeoPoint origin,
    required GeoPoint destination,
    required RoutingProfile profile,
    String language = 'en-US',
    bool forceRefresh = false,
  }) async {
    requests++;
    return NavigationRoute(
      profile: profile,
      points: [origin, destination],
      distanceMeters: profile == RoutingProfile.auto ? 1000 : 400,
      durationSeconds: profile == RoutingProfile.auto ? 180 : 300,
      instructions: [
        NavigationInstruction(
          text: profile == RoutingProfile.auto
              ? 'Continue toward the parking'
              : 'Walk toward the destination',
          distanceMeters: profile == RoutingProfile.auto ? 1000 : 400,
          durationSeconds: profile == RoutingProfile.auto ? 180 : 300,
          maneuverType: profile == RoutingProfile.auto ? 10 : 8,
          beginShapeIndex: 0,
          endShapeIndex: 1,
        ),
      ],
    );
  }
}
