import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/location/geo_point.dart';
import '../domain/entities/cafe_route.dart';

class RoutesApiException implements Exception {
  const RoutesApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => 'RoutesApiException($statusCode): $message';
}

/// Client for Google Routes API v2 (`directions/v2:computeRoutes`) supporting
/// both single-stop and multi-stop Coffee Crawl routes.
class GoogleRoutesApiClient {
  GoogleRoutesApiClient({
    required this._apiKey,
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client();

  final String _apiKey;
  final http.Client _httpClient;

  static const String _endpoint =
      'https://routes.googleapis.com/directions/v2:computeRoutes';

  Future<CafeRoute> computeRoute({
    required String cafeId,
    required GeoPoint origin,
    required GeoPoint destination,
    required TravelMode travelMode,
  }) {
    return computeMultiStopRoute(
      routeId: cafeId,
      origin: origin,
      stops: [destination],
      travelMode: travelMode,
    );
  }

  Future<CafeRoute> computeMultiStopRoute({
    required String routeId,
    required GeoPoint origin,
    required List<GeoPoint> stops,
    required TravelMode travelMode,
  }) async {
    assert(stops.isNotEmpty, 'At least one destination stop is required.');

    if (_apiKey.trim().isEmpty) {
      return approximateMultiStopRoute(
        routeId: routeId,
        origin: origin,
        stops: stops,
        travelMode: travelMode,
      );
    }

    final destination = stops.last;
    final intermediates = stops.length > 1
        ? stops
            .sublist(0, stops.length - 1)
            .map(
              (point) => {
                'location': {
                  'latLng': {
                    'latitude': point.latitude,
                    'longitude': point.longitude,
                  },
                },
              },
            )
            .toList(growable: false)
        : null;

    // Google Routes API v2 does not support `intermediates` with TRANSIT.
    final effectiveMode =
        (intermediates != null && travelMode == TravelMode.transit)
            ? TravelMode.walking
            : travelMode;

    final body = <String, dynamic>{
      'origin': {
        'location': {
          'latLng': {
            'latitude': origin.latitude,
            'longitude': origin.longitude,
          },
        },
      },
      'destination': {
        'location': {
          'latLng': {
            'latitude': destination.latitude,
            'longitude': destination.longitude,
          },
        },
      },
      'intermediates': ?intermediates,
      'travelMode': effectiveMode.apiValue,
      if (effectiveMode == TravelMode.driving)
        'routingPreference': 'TRAFFIC_AWARE',
      'units': 'METRIC',
    };

    try {
      final response = await _httpClient.post(
        Uri.parse(_endpoint),
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': _apiKey,
          'X-Goog-FieldMask':
              'routes.duration,routes.distanceMeters,routes.polyline.encodedPolyline',
        },
        body: jsonEncode(body),
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return approximateMultiStopRoute(
          routeId: routeId,
          origin: origin,
          stops: stops,
          travelMode: travelMode,
        );
      }

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final routes = decoded['routes'] as List<dynamic>? ?? const [];
      if (routes.isEmpty) {
        return approximateMultiStopRoute(
          routeId: routeId,
          origin: origin,
          stops: stops,
          travelMode: travelMode,
        );
      }

      final firstRoute = routes.first as Map<String, dynamic>;
      final distanceMeters =
          (firstRoute['distanceMeters'] as num?)?.toInt() ??
              _sumStraightDistance(origin, stops);
      final durationStr = firstRoute['duration'] as String? ?? '300s';
      final durationSeconds = _parseDurationSeconds(durationStr);

      final encodedPolyline =
          (firstRoute['polyline'] as Map<String, dynamic>?)?['encodedPolyline']
              as String?;
      final points = encodedPolyline != null && encodedPolyline.isNotEmpty
          ? PolylineCodec.decode(encodedPolyline)
          : [origin, ...stops];

      return CafeRoute(
        cafeId: routeId,
        travelMode: travelMode,
        polylinePoints: points,
        distanceMeters: distanceMeters,
        durationSeconds: durationSeconds,
      );
    } catch (_) {
      return approximateMultiStopRoute(
        routeId: routeId,
        origin: origin,
        stops: stops,
        travelMode: travelMode,
      );
    }
  }

  static CafeRoute approximateRoute({
    required String cafeId,
    required GeoPoint origin,
    required GeoPoint destination,
    required TravelMode travelMode,
  }) {
    return approximateMultiStopRoute(
      routeId: cafeId,
      origin: origin,
      stops: [destination],
      travelMode: travelMode,
    );
  }

  static CafeRoute approximateMultiStopRoute({
    required String routeId,
    required GeoPoint origin,
    required List<GeoPoint> stops,
    required TravelMode travelMode,
  }) {
    final points = <GeoPoint>[origin];
    var totalMeters = 0;

    var prev = origin;
    for (final stop in stops) {
      final segmentMeters =
          (prev.distanceMetersTo(stop) * 1.24).round().clamp(60, 50000);
      totalMeters += segmentMeters;
      points.add(
        GeoPoint(
          (prev.latitude + stop.latitude) / 2 + 0.00035,
          (prev.longitude + stop.longitude) / 2 - 0.00028,
        ),
      );
      points.add(stop);
      prev = stop;
    }

    final speedMetersPerSecond = switch (travelMode) {
      TravelMode.walking => 1.35,
      TravelMode.driving => 8.5,
      TravelMode.transit => 5.5,
    };
    final durationSeconds = (totalMeters / speedMetersPerSecond).round();

    return CafeRoute(
      cafeId: routeId,
      travelMode: travelMode,
      polylinePoints: points,
      distanceMeters: totalMeters,
      durationSeconds: durationSeconds,
      isApproximate: true,
    );
  }

  static int _sumStraightDistance(GeoPoint origin, List<GeoPoint> stops) {
    var total = 0.0;
    var prev = origin;
    for (final stop in stops) {
      total += prev.distanceMetersTo(stop);
      prev = stop;
    }
    return total.round();
  }

  static int _parseDurationSeconds(String raw) {
    final cleaned = raw.replaceAll('s', '');
    return double.tryParse(cleaned)?.round() ?? 300;
  }
}

/// Standard Google Encoded Polyline Algorithm Format decoder.
abstract final class PolylineCodec {
  static List<GeoPoint> decode(String encoded) {
    final points = <GeoPoint>[];
    int index = 0;
    int lat = 0;
    int lng = 0;

    while (index < encoded.length) {
      int b;
      int shift = 0;
      int result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20 && index < encoded.length);
      final dlat = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20 && index < encoded.length);
      final dlng = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
      lng += dlng;

      points.add(GeoPoint(lat / 1e5, lng / 1e5));
    }

    return points;
  }
}
