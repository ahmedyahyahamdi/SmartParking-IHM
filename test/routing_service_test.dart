import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_parking/models/geo_point.dart';
import 'package:smart_parking/models/navigation_route.dart';
import 'package:smart_parking/services/routing_service.dart';

void main() {
  const origin = GeoPoint(36.8065, 10.1815);
  const destination = GeoPoint(36.8008, 10.1801);
  const officialPolyline6 = 'e~epoA|jfpOiDaK';

  test('decodes the official Valhalla polyline6 example', () {
    final points = RoutingService.decodePolyline6(officialPolyline6);

    expect(points, hasLength(2));
    expect(points[0].latitude, closeTo(42.225139, .0000001));
    expect(points[0].longitude, closeTo(-8.670911, .0000001));
    expect(points[1].latitude, closeTo(42.225224, .0000001));
    expect(points[1].longitude, closeTo(-8.670718, .0000001));
  });

  test('requests and parses auto and pedestrian routes', () async {
    final costings = <String>[];
    final languages = <String>[];
    final client = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url, Uri.parse('https://routing.test/route'));
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      costings.add(body['costing'] as String);
      languages.add(body['language'] as String);
      expect(body['units'], 'kilometers');
      expect(body['directions_type'], 'instructions');
      final locations = body['locations'] as List<dynamic>;
      expect(locations, hasLength(2));
      return http.Response(
        _validResponse(shape: officialPolyline6),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final service = RoutingService(
      client: client,
      endpoint: Uri.parse('https://routing.test/route'),
      minimumRequestInterval: Duration.zero,
    );

    final auto = await service.getRoute(
      origin: origin,
      destination: destination,
      profile: RoutingProfile.auto,
      language: 'fr-FR',
    );
    final pedestrian = await service.getRoute(
      origin: origin,
      destination: destination,
      profile: RoutingProfile.pedestrian,
    );

    expect(costings, ['auto', 'pedestrian']);
    expect(languages, ['fr-FR', 'en-US']);
    expect(auto.profile, RoutingProfile.auto);
    expect(pedestrian.profile, RoutingProfile.pedestrian);
    expect(auto.distanceMeters, 1250);
    expect(auto.durationSeconds, 95);
    expect(auto.firstInstruction, 'Head north');
    expect(auto.instructions.single.distanceMeters, 400);
    expect(auto.instructions.single.maneuverType, 8);
    expect(auto.instructions.single.beginShapeIndex, 0);
    expect(auto.instructions.single.endShapeIndex, 1);
    expect(auto.points, hasLength(2));
  });

  test('returns a cached route without repeating the HTTP request', () async {
    var requests = 0;
    final service = RoutingService(
      client: MockClient((_) async {
        requests++;
        return http.Response(_validResponse(shape: officialPolyline6), 200);
      }),
      minimumRequestInterval: Duration.zero,
    );

    final first = await service.getRoute(
      origin: origin,
      destination: destination,
      profile: RoutingProfile.auto,
    );
    final second = await service.getRoute(
      origin: origin,
      destination: destination,
      profile: RoutingProfile.auto,
    );

    expect(requests, 1);
    expect(identical(first, second), isTrue);
  });

  test('uses a 30 second timeout by default', () {
    final service = RoutingService();

    expect(service.timeout, const Duration(seconds: 30));
    expect(service.retryDelay, const Duration(seconds: 2));
  });

  test('retries one timeout once and returns the recovered route', () async {
    var requests = 0;
    final service = RoutingService(
      client: MockClient((_) async {
        requests++;
        if (requests == 1) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
        return http.Response(_validResponse(shape: officialPolyline6), 200);
      }),
      timeout: const Duration(milliseconds: 1),
      retryDelay: Duration.zero,
      minimumRequestInterval: Duration.zero,
    );

    final route = await service.getRoute(
      origin: origin,
      destination: destination,
      profile: RoutingProfile.auto,
    );

    expect(requests, 2);
    expect(route.distanceMeters, 1250);
  });

  test('retries one temporary network failure once', () async {
    var requests = 0;
    final service = RoutingService(
      client: MockClient((_) async {
        requests++;
        if (requests == 1) throw http.ClientException('offline');
        return http.Response(_validResponse(shape: officialPolyline6), 200);
      }),
      retryDelay: Duration.zero,
      minimumRequestInterval: Duration.zero,
    );

    await service.getRoute(
      origin: origin,
      destination: destination,
      profile: RoutingProfile.auto,
    );

    expect(requests, 2);
  });

  test('does not retry the same route more than once', () async {
    var requests = 0;
    final service = RoutingService(
      client: MockClient((_) {
        requests++;
        throw http.ClientException('offline');
      }),
      retryDelay: Duration.zero,
      minimumRequestInterval: Duration.zero,
    );

    await expectLater(
      service.getRoute(
        origin: origin,
        destination: destination,
        profile: RoutingProfile.auto,
      ),
      throwsA(
        isA<RoutingException>().having(
          (error) => error.failure,
          'failure',
          RoutingFailure.network,
        ),
      ),
    );

    expect(requests, 2);
  });

  test('shares an in-flight request for the same route', () async {
    var requests = 0;
    final responseGate = Completer<void>();
    final service = RoutingService(
      client: MockClient((_) async {
        requests++;
        await responseGate.future;
        return http.Response(_validResponse(shape: officialPolyline6), 200);
      }),
      minimumRequestInterval: Duration.zero,
    );

    final first = service.getRoute(
      origin: origin,
      destination: destination,
      profile: RoutingProfile.auto,
      forceRefresh: true,
    );
    final second = service.getRoute(
      origin: origin,
      destination: destination,
      profile: RoutingProfile.auto,
      forceRefresh: true,
    );
    responseGate.complete();

    final routes = await Future.wait([first, second]);
    expect(requests, 1);
    expect(identical(routes[0], routes[1]), isTrue);
  });

  test(
    'reports timeout, network, HTTP and invalid response failures',
    () async {
      Future<RoutingException> failureFrom(
        MockClient client, {
        Duration timeout = const Duration(seconds: 1),
      }) async {
        final service = RoutingService(
          client: client,
          timeout: timeout,
          retryDelay: Duration.zero,
          minimumRequestInterval: Duration.zero,
        );
        try {
          await service.getRoute(
            origin: origin,
            destination: destination,
            profile: RoutingProfile.auto,
          );
          fail('Expected a RoutingException.');
        } on RoutingException catch (error) {
          return error;
        }
      }

      final timeout = await failureFrom(
        MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 30));
          return http.Response('{}', 200);
        }),
        timeout: const Duration(milliseconds: 1),
      );
      expect(timeout.failure, RoutingFailure.timeout);

      final network = await failureFrom(
        MockClient((_) => throw http.ClientException('offline')),
      );
      expect(network.failure, RoutingFailure.network);

      final rateLimited = await failureFrom(
        MockClient((_) async => http.Response('{}', 429)),
      );
      expect(rateLimited.failure, RoutingFailure.http);
      expect(rateLimited.statusCode, 429);

      final invalid = await failureFrom(
        MockClient((_) async => http.Response('{"trip":{}}', 200)),
      );
      expect(invalid.failure, RoutingFailure.invalidResponse);
    },
  );

  test('rejects a truncated polyline instead of displaying a false route', () {
    expect(
      () => RoutingService.decodePolyline6('e~epoA|'),
      throwsA(isA<FormatException>()),
    );
  });
}

String _validResponse({required String shape}) => jsonEncode({
  'trip': {
    'summary': {'length': 1.25, 'time': 95},
    'legs': [
      {
        'shape': shape,
        'maneuvers': [
          {
            'instruction': 'Head north',
            'length': .4,
            'time': 30,
            'type': 8,
            'begin_shape_index': 0,
            'end_shape_index': 1,
          },
        ],
      },
    ],
  },
});
