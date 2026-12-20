import '../../../core/config/app_config.dart';
import '../../../core/location/geo_point.dart';
import '../../../core/storage/cafe_local_storage.dart';
import '../domain/entities/cafe.dart';
import '../domain/entities/cafe_route.dart';
import '../domain/entities/cafe_user_record.dart';
import '../domain/repositories/cafe_repository.dart';
import 'google_places_api_client.dart';
import 'google_routes_api_client.dart';

/// Live Google Places API (New) & Google Routes API repository (no mock fallback).
class GoogleCafeRepository implements CafeRepository {
  GoogleCafeRepository({
    required this._localStorage,
    required this._placesClient,
    required this._routesClient,
    String? apiKey,
  }) : _apiKey = apiKey ?? AppConfig.googleMapsApiKey;

  final CafeLocalStorage _localStorage;
  final GooglePlacesApiClient _placesClient;
  final GoogleRoutesApiClient _routesClient;
  final String _apiKey;

  @override
  Future<CafeSearchResult> fetchNearbyCafes({
    required GeoPoint center,
    required int radiusMeters,
    String? searchQuery,
    bool openNowOnly = false,
  }) async {
    if (_apiKey.trim().isEmpty) {
      throw const PlacesApiException(
        'Missing Google Places API key. Configure GOOGLE_MAPS_API_KEY.',
      );
    }

    final trimmedQuery = searchQuery?.trim() ?? '';
    final List<Cafe> places;
    if (trimmedQuery.isNotEmpty) {
      places = await _placesClient.searchText(
        query: trimmedQuery,
        biasCenter: center,
        radiusMeters: radiusMeters,
        openNowOnly: openNowOnly,
      );
    } else {
      final nearby = await _placesClient.searchNearby(
        center: center,
        radiusMeters: radiusMeters,
      );
      places = openNowOnly
          ? nearby.where((c) => c.isOpen).toList(growable: false)
          : nearby;
    }

    final resolvedCenter = (trimmedQuery.isNotEmpty && places.isNotEmpty)
        ? places.first.coordinates
        : center;

    return CafeSearchResult(
      cafes: places,
      resolvedCenter: resolvedCenter,
      isFallbackData: false,
    );
  }

  @override
  Future<ResolvedPlacePoint?> resolveLocationQuery(
    String query, {
    required GeoPoint biasCenter,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return null;

    final parsedCoords = _tryParseLatLng(trimmed);
    if (parsedCoords != null) {
      return ResolvedPlacePoint(label: trimmed, coordinates: parsedCoords);
    }

    if (_apiKey.trim().isEmpty) {
      return null;
    }

    final livePoint = await _placesClient.resolveLocation(
      trimmed,
      biasCenter: biasCenter,
    );
    if (livePoint != null) {
      return ResolvedPlacePoint(label: trimmed, coordinates: livePoint);
    }

    return null;
  }

  @override
  Future<CafeRoute> fetchRoute({
    required GeoPoint origin,
    required Cafe destination,
    required TravelMode travelMode,
  }) {
    return _routesClient.computeRoute(
      cafeId: destination.id,
      origin: origin,
      destination: destination.coordinates,
      travelMode: travelMode,
    );
  }

  @override
  Future<CafeRoute> fetchMultiStopRoute({
    required GeoPoint origin,
    required List<Cafe> stops,
    required TravelMode travelMode,
  }) {
    if (stops.isEmpty) {
      throw ArgumentError('stops must not be empty');
    }
    return _routesClient.computeMultiStopRoute(
      routeId: 'crawl_${stops.map((c) => c.id).join('_')}',
      origin: origin,
      stops: stops.map((c) => c.coordinates).toList(growable: false),
      travelMode: travelMode,
    );
  }

  @override
  Future<Map<String, CafeUserRecord>> loadUserRecords() {
    return _localStorage.loadUserRecords();
  }

  @override
  Future<void> saveUserRecord(CafeUserRecord record) {
    return _localStorage.saveUserRecord(record);
  }

  static GeoPoint? _tryParseLatLng(String text) {
    final parts = text.split(',').map((p) => p.trim()).toList();
    if (parts.length != 2) return null;
    final lat = double.tryParse(parts[0]);
    final lng = double.tryParse(parts[1]);
    if (lat == null || lng == null) return null;
    if (lat.abs() > 90 || lng.abs() > 180) return null;
    return GeoPoint(lat, lng);
  }
}
