import '../../../core/location/geo_point.dart';
import '../../../core/storage/cafe_local_storage.dart';
import '../domain/entities/cafe.dart';
import '../domain/entities/cafe_route.dart';
import '../domain/entities/cafe_user_record.dart';
import '../domain/repositories/cafe_repository.dart';
import 'google_routes_api_client.dart';
import 'mock_cafe_data.dart';

/// Deterministic mock repository used in tests and offline fallback mode.
class MockCafeRepository implements CafeRepository {
  MockCafeRepository({
    required this._localStorage,
    this.simulatedDelay = const Duration(milliseconds: 500),
  });

  final CafeLocalStorage _localStorage;
  final Duration simulatedDelay;

  @override
  Future<CafeSearchResult> fetchNearbyCafes({
    required GeoPoint center,
    required int radiusMeters,
    String? searchQuery,
    bool openNowOnly = false,
  }) async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }

    var cafes = MockCafeData.anchoredAround(
      center,
      maxRadiusMeters: radiusMeters,
    );

    if (openNowOnly) {
      cafes = cafes.where((c) => c.isOpen).toList(growable: false);
    }

    return CafeSearchResult(
      cafes: cafes,
      resolvedCenter: center,
      isFallbackData: true,
    );
  }

  @override
  Future<ResolvedPlacePoint?> resolveLocationQuery(
    String query, {
    required GeoPoint biasCenter,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return null;

    final parts = trimmed.split(',').map((p) => p.trim()).toList();
    if (parts.length == 2) {
      final lat = double.tryParse(parts[0]);
      final lng = double.tryParse(parts[1]);
      if (lat != null && lng != null) {
        return ResolvedPlacePoint(
          label: trimmed,
          coordinates: GeoPoint(lat, lng),
        );
      }
    }

    return ResolvedPlacePoint(
      label: trimmed,
      coordinates: GeoPoint(
        biasCenter.latitude + 0.007,
        biasCenter.longitude + 0.008,
      ),
    );
  }

  @override
  Future<CafeRoute> fetchRoute({
    required GeoPoint origin,
    required Cafe destination,
    required TravelMode travelMode,
  }) async {
    return GoogleRoutesApiClient.approximateRoute(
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
  }) async {
    return GoogleRoutesApiClient.approximateMultiStopRoute(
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
}
