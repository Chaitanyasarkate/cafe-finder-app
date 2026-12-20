import 'dart:async';

import 'package:cafe_finder/core/location/geo_point.dart';
import 'package:cafe_finder/core/location/location_service.dart';

class FakeLocationService implements LocationService {
  FakeLocationService({
    LocationResolution? initialResolution,
  }) : _resolution = initialResolution ??
            const LocationResolution(
              coordinates: LocationService.defaultFallbackLocation,
              status: LocationAccessStatus.granted,
              isFallback: false,
            );

  LocationResolution _resolution;
  final StreamController<GeoPoint> _streamController =
      StreamController<GeoPoint>.broadcast();

  bool openedAppSettings = false;
  bool openedLocationSettings = false;

  bool get hasActiveListeners => _streamController.hasListener;
  int? lastRequestedDistanceFilterMeters;

  void setResolution(LocationResolution next) {
    _resolution = next;
  }

  void emitLocation(GeoPoint point) {
    _streamController.add(point);
  }

  @override
  Future<LocationResolution> resolveCurrentLocation() async => _resolution;

  @override
  Stream<GeoPoint> watchLocation({
    int distanceFilterMeters = LocationService.defaultDistanceFilterMeters,
  }) {
    lastRequestedDistanceFilterMeters = distanceFilterMeters;
    return _streamController.stream;
  }

  @override
  Future<bool> openAppSettings() async {
    openedAppSettings = true;
    return true;
  }

  @override
  Future<bool> openLocationSettings() async {
    openedLocationSettings = true;
    return true;
  }

  void dispose() {
    _streamController.close();
  }
}
