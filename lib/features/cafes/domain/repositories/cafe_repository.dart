import 'package:flutter/foundation.dart';

import '../../../../core/location/geo_point.dart';
import '../entities/cafe.dart';
import '../entities/cafe_route.dart';
import '../entities/cafe_user_record.dart';

@immutable
class CafeSearchResult {
  const CafeSearchResult({
    required this.cafes,
    required this.resolvedCenter,
    this.isFallbackData = false,
    this.notice,
  });

  final List<Cafe> cafes;
  final GeoPoint resolvedCenter;
  final bool isFallbackData;
  final String? notice;
}

@immutable
class ResolvedPlacePoint {
  const ResolvedPlacePoint({
    required this.label,
    required this.coordinates,
  });

  final String label;
  final GeoPoint coordinates;
}

/// Repository abstraction separating discovery UI from Google Places/Routes APIs
/// or mock/test sources.
abstract interface class CafeRepository {
  Future<CafeSearchResult> fetchNearbyCafes({
    required GeoPoint center,
    required int radiusMeters,
    String? searchQuery,
    bool openNowOnly = false,
  });

  Future<ResolvedPlacePoint?> resolveLocationQuery(
    String query, {
    required GeoPoint biasCenter,
  });

  Future<CafeRoute> fetchRoute({
    required GeoPoint origin,
    required Cafe destination,
    required TravelMode travelMode,
  });

  Future<CafeRoute> fetchMultiStopRoute({
    required GeoPoint origin,
    required List<Cafe> stops,
    required TravelMode travelMode,
  });

  Future<Map<String, CafeUserRecord>> loadUserRecords();

  Future<void> saveUserRecord(CafeUserRecord record);
}
