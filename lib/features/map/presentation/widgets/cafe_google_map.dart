import 'dart:async';

import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/location/geo_point.dart';
import '../../../../core/theme/map_styles.dart';
import '../../../cafes/domain/entities/cafe.dart';
import '../../../cafes/domain/entities/cafe_route.dart';

/// Imperative camera helper for [CafeGoogleMap].
class CafeMapController {
  void Function(GeoPoint target, {double zoom})? _onAnimateTo;
  void Function(List<GeoPoint> points)? _onFitBounds;

  void animateTo(GeoPoint target, {double zoom = 14.8}) {
    _onAnimateTo?.call(target, zoom: zoom);
  }

  void fitPoints(List<GeoPoint> points) {
    _onFitBounds?.call(points);
  }

  void _attach({
    required void Function(GeoPoint target, {double zoom}) onAnimateTo,
    required void Function(List<GeoPoint> points) onFitBounds,
  }) {
    _onAnimateTo = onAnimateTo;
    _onFitBounds = onFitBounds;
  }

  void _detach() {
    _onAnimateTo = null;
    _onFitBounds = null;
  }
}

/// Full-screen Google Maps view styled for the warm coffee-shop design system,
/// displaying live user location, search radius circle, café markers, and route polylines.
class CafeGoogleMap extends StatefulWidget {
  const CafeGoogleMap({
    super.key,
    required this.cafes,
    required this.userLocation,
    required this.searchCenter,
    required this.searchRadiusMeters,
    required this.selectedCafeId,
    required this.bookmarkedIds,
    required this.activeRoute,
    required this.isDarkMode,
    required this.isFallbackLocation,
    required this.cameraFocusNonce,
    required this.onCafeMarkerTapped,
    this.midpointLocation,
    this.mapController,
  });

  final List<Cafe> cafes;
  final GeoPoint userLocation;
  final GeoPoint searchCenter;
  final int searchRadiusMeters;
  final String? selectedCafeId;
  final Set<String> bookmarkedIds;
  final CafeRoute? activeRoute;
  final bool isDarkMode;
  final bool isFallbackLocation;
  final int cameraFocusNonce;
  final ValueChanged<Cafe> onCafeMarkerTapped;
  final GeoPoint? midpointLocation;
  final CafeMapController? mapController;

  @override
  State<CafeGoogleMap> createState() => _CafeGoogleMapState();
}

class _CafeGoogleMapState extends State<CafeGoogleMap> {
  final Completer<GoogleMapController> _googleMapController =
      Completer<GoogleMapController>();

  @override
  void initState() {
    super.initState();
    widget.mapController?._attach(
      onAnimateTo: _animateToPoint,
      onFitBounds: _fitPoints,
    );
  }

  @override
  void didUpdateWidget(covariant CafeGoogleMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mapController != widget.mapController) {
      oldWidget.mapController?._detach();
      widget.mapController?._attach(
        onAnimateTo: _animateToPoint,
        onFitBounds: _fitPoints,
      );
    }

    if (oldWidget.cameraFocusNonce != widget.cameraFocusNonce) {
      _animateToPoint(widget.searchCenter, zoom: _zoomForRadius(widget.searchRadiusMeters));
    }

    if (oldWidget.activeRoute != widget.activeRoute &&
        widget.activeRoute != null &&
        widget.activeRoute!.polylinePoints.length >= 2) {
      _fitPoints(widget.activeRoute!.polylinePoints);
    }
  }

  @override
  void dispose() {
    widget.mapController?._detach();
    super.dispose();
  }

  double _zoomForRadius(int meters) {
    if (meters <= 1000) return 15.0;
    if (meters <= 2000) return 14.0;
    return 12.8;
  }

  Future<void> _animateToPoint(GeoPoint point, {double zoom = 14.5}) async {
    if (!_googleMapController.isCompleted) return;
    final controller = await _googleMapController.future;
    await controller.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(
          target: LatLng(point.latitude, point.longitude),
          zoom: zoom,
        ),
      ),
    );
  }

  Future<void> _fitPoints(List<GeoPoint> points) async {
    if (!_googleMapController.isCompleted || points.length < 2) return;
    final controller = await _googleMapController.future;

    var minLat = points.first.latitude;
    var maxLat = points.first.latitude;
    var minLng = points.first.longitude;
    var maxLng = points.first.longitude;

    for (final p in points) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }

    if ((maxLat - minLat).abs() < 0.0005 && (maxLng - minLng).abs() < 0.0005) {
      await _animateToPoint(points.first, zoom: 15.2);
      return;
    }

    final bounds = LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );
    await controller.animateCamera(CameraUpdate.newLatLngBounds(bounds, 72));
  }

  Set<Marker> _buildMarkers() {
    final markers = <Marker>{
      Marker(
        markerId: const MarkerId('user_origin'),
        position: LatLng(
          widget.userLocation.latitude,
          widget.userLocation.longitude,
        ),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
        infoWindow: InfoWindow(
          title: widget.isFallbackLocation ? 'Search Center' : 'You are here',
        ),
        zIndexInt: 1,
      ),
    };

    if (widget.midpointLocation != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('meet_in_middle'),
          position: LatLng(
            widget.midpointLocation!.latitude,
            widget.midpointLocation!.longitude,
          ),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueViolet,
          ),
          infoWindow: const InfoWindow(title: 'Meet in the Middle'),
          zIndexInt: 2,
        ),
      );
    }

    for (final cafe in widget.cafes) {
      final isSelected = cafe.id == widget.selectedCafeId;
      final isBookmarked = widget.bookmarkedIds.contains(cafe.id);

      final double hue;
      if (isSelected) {
        hue = BitmapDescriptor.hueGreen;
      } else if (isBookmarked) {
        hue = BitmapDescriptor.hueOrange;
      } else if (cafe.isOpen) {
        hue = BitmapDescriptor.hueRed;
      } else {
        hue = BitmapDescriptor.hueRose;
      }

      markers.add(
        Marker(
          markerId: MarkerId(cafe.id),
          position: LatLng(cafe.latitude, cafe.longitude),
          icon: BitmapDescriptor.defaultMarkerWithHue(hue),
          zIndexInt: isSelected ? 3 : 2,
          infoWindow: InfoWindow(
            title: cafe.name,
            snippet: '${cafe.rating.toStringAsFixed(1)} ★ • ${cafe.formattedDistance}',
            onTap: () => widget.onCafeMarkerTapped(cafe),
          ),
          onTap: () => widget.onCafeMarkerTapped(cafe),
        ),
      );
    }

    return markers;
  }

  Set<Polyline> _buildPolylines(ColorScheme colorScheme) {
    final route = widget.activeRoute;
    if (route == null || route.polylinePoints.length < 2) {
      return const {};
    }

    return {
      Polyline(
        polylineId: PolylineId('route_${route.cafeId}_${route.travelMode.name}'),
        points: route.polylinePoints
            .map((p) => LatLng(p.latitude, p.longitude))
            .toList(growable: false),
        color: colorScheme.tertiary,
        width: 5,
        startCap: Cap.roundCap,
        endCap: Cap.roundCap,
        jointType: JointType.round,
        patterns: route.travelMode == TravelMode.walking
            ? [PatternItem.dash(18), PatternItem.gap(10)]
            : const [],
      ),
    };
  }

  Set<Circle> _buildRadiusCircle(ColorScheme colorScheme) {
    return {
      Circle(
        circleId: const CircleId('search_radius'),
        center: LatLng(
          widget.searchCenter.latitude,
          widget.searchCenter.longitude,
        ),
        radius: widget.searchRadiusMeters.toDouble(),
        fillColor: colorScheme.tertiary.withValues(alpha: 0.08),
        strokeColor: colorScheme.tertiary.withValues(alpha: 0.38),
        strokeWidth: 2,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return GoogleMap(
      initialCameraPosition: CameraPosition(
        target: LatLng(
          widget.searchCenter.latitude,
          widget.searchCenter.longitude,
        ),
        zoom: _zoomForRadius(widget.searchRadiusMeters),
      ),
      style: widget.isDarkMode ? MapStyles.warmDark : MapStyles.warmLight,
      myLocationEnabled: !widget.isFallbackLocation,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      compassEnabled: false,
      mapToolbarEnabled: false,
      padding: const EdgeInsets.only(top: 112, bottom: 260),
      markers: _buildMarkers(),
      polylines: _buildPolylines(colorScheme),
      circles: _buildRadiusCircle(colorScheme),
      onMapCreated: (controller) {
        if (!_googleMapController.isCompleted) {
          _googleMapController.complete(controller);
        }
      },
    );
  }
}
