import 'package:flutter/foundation.dart';

import '../../../../core/location/geo_point.dart';

/// Supported route travel modes matching Google Routes API v2.
enum TravelMode {
  walking('Walking', 'WALK'),
  driving('Driving', 'DRIVE'),
  transit('Transit', 'TRANSIT');

  const TravelMode(this.label, this.apiValue);
  final String label;
  final String apiValue;
}

/// Computed route geometry, distance, and ETA between user and destination café.
@immutable
class CafeRoute {
  const CafeRoute({
    required this.cafeId,
    required this.travelMode,
    required this.polylinePoints,
    required this.distanceMeters,
    required this.durationSeconds,
    this.isApproximate = false,
  });

  final String cafeId;
  final TravelMode travelMode;
  final List<GeoPoint> polylinePoints;
  final int distanceMeters;
  final int durationSeconds;
  final bool isApproximate;

  String get formattedDistance {
    if (distanceMeters < 1000) {
      return '$distanceMeters m';
    }
    return '${(distanceMeters / 1000.0).toStringAsFixed(1)} km';
  }

  String get formattedDuration {
    final totalMinutes = (durationSeconds / 60).ceil().clamp(1, 999);
    if (totalMinutes < 60) {
      return '$totalMinutes min';
    }
    final hours = totalMinutes ~/ 60;
    final mins = totalMinutes % 60;
    return mins == 0 ? '$hours hr' : '$hours hr $mins min';
  }
}
