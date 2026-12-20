import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import 'geo_point.dart';

enum LocationAccessStatus {
  granted,
  denied,
  deniedForever,
  serviceDisabled,
}

@immutable
class LocationResolution {
  const LocationResolution({
    required this.coordinates,
    required this.status,
    required this.isFallback,
    this.statusMessage,
  });

  final GeoPoint coordinates;
  final LocationAccessStatus status;
  final bool isFallback;
  final String? statusMessage;
}

/// Location & permission boundary wrapping `geolocator` with graceful fallback
/// and distance-throttled coordinate streaming.
abstract interface class LocationService {
  static const GeoPoint defaultFallbackLocation = GeoPoint(37.7749, -122.4194);
  static const int defaultDistanceFilterMeters = 25;

  Future<LocationResolution> resolveCurrentLocation();

  Stream<GeoPoint> watchLocation({
    int distanceFilterMeters = defaultDistanceFilterMeters,
  });

  Future<bool> openAppSettings();

  Future<bool> openLocationSettings();
}

class GeolocatorLocationService implements LocationService {
  GeolocatorLocationService({
    this.fallbackLocation = LocationService.defaultFallbackLocation,
  });

  final GeoPoint fallbackLocation;

  @override
  Future<LocationResolution> resolveCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return LocationResolution(
          coordinates: fallbackLocation,
          status: LocationAccessStatus.serviceDisabled,
          isFallback: true,
          statusMessage:
              'Location services are turned off. Showing cafés around downtown.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        return LocationResolution(
          coordinates: fallbackLocation,
          status: LocationAccessStatus.denied,
          isFallback: true,
          statusMessage:
              'Location permission denied. Tap Retry or search any neighborhood.',
        );
      }

      if (permission == LocationPermission.deniedForever) {
        return LocationResolution(
          coordinates: fallbackLocation,
          status: LocationAccessStatus.deniedForever,
          isFallback: true,
          statusMessage:
              'Location permission permanently denied. Enable it in Settings for live GPS.',
        );
      }

      Position? position;
      try {
        position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 10),
          ),
        );
        debugPrint(
          '[GPS] Geolocator.getCurrentPosition() -> '
          'lat=${position.latitude}, lng=${position.longitude}',
        );
      } catch (error) {
        debugPrint('[GPS] getCurrentPosition failed ($error); trying lastKnown');
        position = await Geolocator.getLastKnownPosition();
        if (position != null) {
          debugPrint(
            '[GPS] Geolocator.getLastKnownPosition() -> '
            'lat=${position.latitude}, lng=${position.longitude}',
          );
        }
      }

      if (position == null) {
        return LocationResolution(
          coordinates: fallbackLocation,
          status: LocationAccessStatus.granted,
          isFallback: true,
          statusMessage:
              'Could not acquire GPS fix yet. Enable GPS or set an emulator location.',
        );
      }

      return LocationResolution(
        coordinates: GeoPoint(position.latitude, position.longitude),
        status: LocationAccessStatus.granted,
        isFallback: false,
      );
    } catch (_) {
      return LocationResolution(
        coordinates: fallbackLocation,
        status: LocationAccessStatus.denied,
        isFallback: true,
        statusMessage: 'Unable to access GPS. Check location permissions.',
      );
    }
  }

  @override
  Stream<GeoPoint> watchLocation({
    int distanceFilterMeters = LocationService.defaultDistanceFilterMeters,
  }) {
    GeoPoint? lastEmitted;

    return Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: distanceFilterMeters,
      ),
    )
        .map((pos) {
          debugPrint(
            '[GPS] Live stream position -> lat=${pos.latitude}, lng=${pos.longitude}',
          );
          return GeoPoint(pos.latitude, pos.longitude);
        })
        .where((point) {
          // Software-level distance guard so rapid jittery fixes don't churn map state.
          if (lastEmitted == null) {
            lastEmitted = point;
            return true;
          }
          final delta = lastEmitted!.distanceMetersTo(point);
          if (delta >= distanceFilterMeters) {
            lastEmitted = point;
            return true;
          }
          return false;
        })
        .handleError((_) {});
  }

  @override
  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  @override
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();
}
