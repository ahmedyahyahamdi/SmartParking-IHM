import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/geo_point.dart';
import '../models/navigation_route.dart';

enum RoutingFailure { timeout, network, http, invalidResponse }

class RoutingException implements Exception {
  const RoutingException(this.failure, this.message, {this.statusCode});

  final RoutingFailure failure;
  final String message;
  final int? statusCode;

  @override
  String toString() => 'RoutingException($failure): $message';
}

class RoutingService {
  RoutingService({
    http.Client? client,
    Uri? endpoint,
    this.timeout = const Duration(seconds: 30),
    this.retryDelay = const Duration(seconds: 2),
    this.minimumRequestInterval = const Duration(seconds: 1),
  }) : _client = client ?? http.Client(),
       endpoint = endpoint ?? defaultEndpoint;

  static const _endpointFromEnvironment = String.fromEnvironment(
    'VALHALLA_ROUTE_ENDPOINT',
    defaultValue: 'https://valhalla1.openstreetmap.de/route',
  );

  static final Uri defaultEndpoint = Uri.parse(_endpointFromEnvironment);
  static final RoutingService shared = RoutingService();

  final http.Client _client;
  final Uri endpoint;
  final Duration timeout;
  final Duration retryDelay;
  final Duration minimumRequestInterval;

  final Map<String, NavigationRoute> _cache = {};
  final Map<String, Future<NavigationRoute>> _pending = {};
  Future<void> _requestQueue = Future.value();
  DateTime? _lastRequestAt;

  Future<NavigationRoute> getRoute({
    required GeoPoint origin,
    required GeoPoint destination,
    required RoutingProfile profile,
    String language = 'en-US',
    bool forceRefresh = false,
  }) {
    final key = _cacheKey(origin, destination, profile, language);
    if (!forceRefresh) {
      final cached = _cache[key];
      if (cached != null) return Future.value(cached);
    }

    final pending = _pending[key];
    if (pending != null) return pending;

    final request = _enqueueRequest(
      () => _requestRouteWithRetry(
        origin: origin,
        destination: destination,
        profile: profile,
        language: language,
      ),
    );
    final trackedRequest = _trackRequest(key, request);
    _pending[key] = trackedRequest;
    return trackedRequest;
  }

  Future<NavigationRoute> _requestRouteWithRetry({
    required GeoPoint origin,
    required GeoPoint destination,
    required RoutingProfile profile,
    required String language,
  }) async {
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        return await _requestRoute(
          origin: origin,
          destination: destination,
          profile: profile,
          language: language,
        );
      } on RoutingException catch (error) {
        final canRetry =
            attempt == 0 &&
            (error.failure == RoutingFailure.timeout ||
                error.failure == RoutingFailure.network);
        if (!canRetry) rethrow;
        await Future<void>.delayed(retryDelay);
      }
    }
    throw StateError('The routing retry loop completed unexpectedly.');
  }

  Future<NavigationRoute> _trackRequest(
    String key,
    Future<NavigationRoute> request,
  ) async {
    try {
      final route = await request;
      if (_cache.length >= 32 && !_cache.containsKey(key)) {
        _cache.remove(_cache.keys.first);
      }
      _cache[key] = route;
      return route;
    } finally {
      _pending.remove(key);
    }
  }

  Future<NavigationRoute> _enqueueRequest(
    Future<NavigationRoute> Function() operation,
  ) {
    final completer = Completer<NavigationRoute>();
    _requestQueue = _requestQueue.then((_) async {
      final lastRequestAt = _lastRequestAt;
      if (lastRequestAt != null) {
        final elapsed = DateTime.now().difference(lastRequestAt);
        final delay = minimumRequestInterval - elapsed;
        if (!delay.isNegative) await Future<void>.delayed(delay);
      }
      _lastRequestAt = DateTime.now();
      try {
        completer.complete(await operation());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  Future<NavigationRoute> _requestRoute({
    required GeoPoint origin,
    required GeoPoint destination,
    required RoutingProfile profile,
    required String language,
  }) async {
    final payload = jsonEncode({
      'locations': [
        {'lat': origin.latitude, 'lon': origin.longitude},
        {'lat': destination.latitude, 'lon': destination.longitude},
      ],
      'costing': profile.apiValue,
      'units': 'kilometers',
      'language': language,
      'directions_type': 'instructions',
    });

    late final http.Response response;
    try {
      response = await _client
          .post(
            endpoint,
            headers: const {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'User-Agent': 'smart-parking-university-demo/1.0',
            },
            body: payload,
          )
          .timeout(timeout);
    } on TimeoutException {
      throw const RoutingException(
        RoutingFailure.timeout,
        'The routing service did not respond in time.',
      );
    } on http.ClientException catch (error) {
      throw RoutingException(
        RoutingFailure.network,
        'The routing service could not be reached: ${error.message}',
      );
    } on Exception catch (error) {
      throw RoutingException(
        RoutingFailure.network,
        'The routing service could not be reached: $error',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw RoutingException(
        RoutingFailure.http,
        response.statusCode == 429
            ? 'The public routing service rate limit was reached.'
            : 'The routing service returned HTTP ${response.statusCode}.',
        statusCode: response.statusCode,
      );
    }

    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      return _parseRoute(decoded, profile);
    } on RoutingException {
      rethrow;
    } on Object catch (error) {
      throw RoutingException(
        RoutingFailure.invalidResponse,
        'The routing service returned an invalid response: $error',
      );
    }
  }

  static NavigationRoute _parseRoute(Object? decoded, RoutingProfile profile) {
    final root = _object(decoded, 'response');
    final trip = _object(root['trip'], 'trip');
    final summary = _object(trip['summary'], 'trip.summary');
    final lengthKilometers = _number(summary['length'], 'trip.summary.length');
    final durationSeconds = _number(summary['time'], 'trip.summary.time');
    if (lengthKilometers < 0 || durationSeconds < 0) {
      throw const FormatException('Route summary values cannot be negative.');
    }

    final legs = _list(trip['legs'], 'trip.legs');
    if (legs.isEmpty) throw const FormatException('Route has no legs.');

    final points = <GeoPoint>[];
    final instructions = <NavigationInstruction>[];
    for (var legIndex = 0; legIndex < legs.length; legIndex++) {
      final leg = _object(legs[legIndex], 'trip.legs[$legIndex]');
      final shape = leg['shape'];
      if (shape is! String || shape.isEmpty) {
        throw FormatException('trip.legs[$legIndex].shape is invalid.');
      }
      final legPoints = decodePolyline6(shape);
      if (legPoints.isEmpty) {
        throw FormatException('trip.legs[$legIndex].shape is empty.');
      }
      final overlapsPrevious =
          points.isNotEmpty && _samePoint(points.last, legPoints.first);
      final shapeIndexOffset = points.isEmpty
          ? 0
          : overlapsPrevious
          ? points.length - 1
          : points.length;
      if (overlapsPrevious) {
        points.addAll(legPoints.skip(1));
      } else {
        points.addAll(legPoints);
      }

      final maneuvers = _list(
        leg['maneuvers'],
        'trip.legs[$legIndex].maneuvers',
      );
      for (var index = 0; index < maneuvers.length; index++) {
        final maneuver = _object(
          maneuvers[index],
          'trip.legs[$legIndex].maneuvers[$index]',
        );
        final instruction = maneuver['instruction'];
        if (instruction is! String || instruction.trim().isEmpty) continue;
        final maneuverLength = maneuver['length'];
        final maneuverTime = maneuver['time'];
        final beginShapeIndex = _optionalInteger(maneuver['begin_shape_index']);
        final endShapeIndex = _optionalInteger(maneuver['end_shape_index']);
        instructions.add(
          NavigationInstruction(
            text: instruction.trim(),
            distanceMeters: maneuverLength is num
                ? maneuverLength.toDouble() * 1000
                : 0,
            durationSeconds: maneuverTime is num ? maneuverTime.round() : 0,
            maneuverType: _optionalInteger(maneuver['type']),
            beginShapeIndex: beginShapeIndex == null
                ? null
                : beginShapeIndex + shapeIndexOffset,
            endShapeIndex: endShapeIndex == null
                ? null
                : endShapeIndex + shapeIndexOffset,
          ),
        );
      }
    }

    return NavigationRoute(
      profile: profile,
      points: points,
      distanceMeters: lengthKilometers * 1000,
      durationSeconds: durationSeconds.round(),
      instructions: instructions,
    );
  }

  static List<GeoPoint> decodePolyline6(String encoded) {
    if (encoded.isEmpty) return const [];
    var index = 0;
    var latitude = 0;
    var longitude = 0;
    final points = <GeoPoint>[];

    int decodeValue() {
      var shift = 0;
      var result = 0;
      var byte = 0x20;
      while (byte >= 0x20) {
        if (index >= encoded.length) {
          throw const FormatException('Truncated encoded polyline.');
        }
        byte = encoded.codeUnitAt(index++) - 63;
        if (byte < 0 || byte > 0x3f || shift > 30) {
          throw const FormatException('Invalid encoded polyline.');
        }
        result |= (byte & 0x1f) << shift;
        shift += 5;
      }
      return (result & 1) != 0 ? ~(result >> 1) : result >> 1;
    }

    while (index < encoded.length) {
      latitude += decodeValue();
      longitude += decodeValue();
      final point = GeoPoint(latitude / 1000000, longitude / 1000000);
      if (point.latitude < -90 ||
          point.latitude > 90 ||
          point.longitude < -180 ||
          point.longitude > 180) {
        throw const FormatException('Decoded coordinate is out of range.');
      }
      points.add(point);
    }
    return points;
  }

  void clearCache() => _cache.clear();

  static String _cacheKey(
    GeoPoint origin,
    GeoPoint destination,
    RoutingProfile profile,
    String language,
  ) =>
      '${profile.apiValue}:$language:'
      '${origin.latitude.toStringAsFixed(6)},${origin.longitude.toStringAsFixed(6)}:'
      '${destination.latitude.toStringAsFixed(6)},${destination.longitude.toStringAsFixed(6)}';

  static Map<String, dynamic> _object(Object? value, String name) {
    if (value is! Map) throw FormatException('$name is not an object.');
    return value.map((key, value) => MapEntry(key.toString(), value));
  }

  static List<dynamic> _list(Object? value, String name) {
    if (value is! List) throw FormatException('$name is not an array.');
    return value;
  }

  static double _number(Object? value, String name) {
    if (value is! num || !value.isFinite) {
      throw FormatException('$name is not a finite number.');
    }
    return value.toDouble();
  }

  static int? _optionalInteger(Object? value) {
    if (value is! num || !value.isFinite || value.roundToDouble() != value) {
      return null;
    }
    return value.toInt();
  }

  static bool _samePoint(GeoPoint first, GeoPoint second) =>
      first.latitude == second.latitude && first.longitude == second.longitude;
}
