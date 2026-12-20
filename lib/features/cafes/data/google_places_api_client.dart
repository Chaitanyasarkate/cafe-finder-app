import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../../../core/location/geo_point.dart';
import '../domain/entities/cafe.dart';
import '../domain/entities/cafe_review.dart';

class PlacesApiException implements Exception {
  const PlacesApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => 'PlacesApiException($statusCode): $message';
}

/// Client for Google Places API (New):
/// - `places:searchNearby`
/// - `places:searchText`
class GooglePlacesApiClient {
  GooglePlacesApiClient({
    required this._apiKey,
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client();

  final String _apiKey;
  final http.Client _httpClient;

  static const String _nearbyEndpoint =
      'https://places.googleapis.com/v1/places:searchNearby';
  static const String _textEndpoint =
      'https://places.googleapis.com/v1/places:searchText';

  static const String _fieldMask =
      'places.id,'
      'places.displayName,'
      'places.formattedAddress,'
      'places.shortFormattedAddress,'
      'places.location,'
      'places.rating,'
      'places.userRatingCount,'
      'places.currentOpeningHours,'
      'places.regularOpeningHours,'
      'places.photos,'
      'places.reviews,'
      'places.editorialSummary,'
      'places.outdoorSeating,'
      'places.goodForGroups';

  static const List<Color> _cardPalette = [
    Color(0xFF7D4E38),
    Color(0xFF2E5A44),
    Color(0xFF9C6644),
    Color(0xFF5A4235),
    Color(0xFF8C5338),
    Color(0xFF39664E),
  ];

  Future<List<Cafe>> searchNearby({
    required GeoPoint center,
    required int radiusMeters,
  }) async {
    assert(_fieldMask.trim().isNotEmpty, 'X-Goog-FieldMask must not be empty');
    final response = await _httpClient.post(
      Uri.parse(_nearbyEndpoint),
      headers: {
        'Content-Type': 'application/json',
        'X-Goog-Api-Key': _apiKey,
        'X-Goog-FieldMask': _fieldMask,
      },
      body: jsonEncode({
        'includedTypes': ['cafe'],
        'maxResultCount': 20,
        'rankPreference': 'DISTANCE',
        'locationRestriction': {
          'circle': {
            'center': {
              'latitude': center.latitude,
              'longitude': center.longitude,
            },
            'radius': radiusMeters.toDouble(),
          },
        },
      }),
    );

    debugPrint('[PlacesAPI] searchNearby statusCode=${response.statusCode}');
    debugPrint('[PlacesAPI] searchNearby body=${response.body}');

    return _parsePlacesResponse(response, origin: center);
  }

  Future<List<Cafe>> searchText({
    required String query,
    required GeoPoint biasCenter,
    required int radiusMeters,
    bool openNowOnly = false,
  }) async {
    final trimmed = query.trim();
    final effectiveQuery =
        trimmed.toLowerCase().contains('cafe') ||
                trimmed.toLowerCase().contains('coffee')
            ? trimmed
            : '$trimmed cafe coffee';

    final payload = <String, dynamic>{
      'textQuery': effectiveQuery,
      'includedType': 'cafe',
      'pageSize': 20,
      'locationBias': {
        'circle': {
          'center': {
            'latitude': biasCenter.latitude,
            'longitude': biasCenter.longitude,
          },
          'radius': radiusMeters.toDouble(),
        },
      },
      if (openNowOnly) 'openNow': true,
    };

    final response = await _httpClient.post(
      Uri.parse(_textEndpoint),
      headers: {
        'Content-Type': 'application/json',
        'X-Goog-Api-Key': _apiKey,
        'X-Goog-FieldMask': _fieldMask,
      },
      body: jsonEncode(payload),
    );

    return _parsePlacesResponse(response, origin: biasCenter);
  }

  /// Resolves an arbitrary neighborhood, address, or landmark via Places Text Search.
  Future<GeoPoint?> resolveLocation(
    String query, {
    required GeoPoint biasCenter,
  }) async {
    final response = await _httpClient.post(
      Uri.parse(_textEndpoint),
      headers: {
        'Content-Type': 'application/json',
        'X-Goog-Api-Key': _apiKey,
        'X-Goog-FieldMask': 'places.displayName,places.location',
      },
      body: jsonEncode({
        'textQuery': query.trim(),
        'pageSize': 1,
        'locationBias': {
          'circle': {
            'center': {
              'latitude': biasCenter.latitude,
              'longitude': biasCenter.longitude,
            },
            'radius': 25000.0,
          },
        },
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      return null;
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final rawPlaces = decoded['places'] as List<dynamic>? ?? const [];
    if (rawPlaces.isEmpty) return null;

    final first = rawPlaces.first as Map<String, dynamic>;
    final loc = first['location'] as Map<String, dynamic>?;
    final lat = (loc?['latitude'] as num?)?.toDouble();
    final lng = (loc?['longitude'] as num?)?.toDouble();
    if (lat == null || lng == null) return null;
    return GeoPoint(lat, lng);
  }

  List<Cafe> _parsePlacesResponse(
    http.Response response, {
    required GeoPoint origin,
  }) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      String message = 'Places API request failed (${response.statusCode}).';
      try {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final error = decoded['error'] as Map<String, dynamic>?;
        if (error?['message'] is String) {
          message = error!['message'] as String;
        }
      } catch (_) {}
      throw PlacesApiException(message, statusCode: response.statusCode);
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final rawPlaces = decoded['places'] as List<dynamic>? ?? const [];

    final cafes = <Cafe>[];
    for (var i = 0; i < rawPlaces.length; i++) {
      final place = rawPlaces[i];
      if (place is Map<String, dynamic>) {
        cafes.add(_mapPlaceToCafe(place, origin: origin, index: i));
      }
    }

    cafes.sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
    return cafes;
  }

  Cafe _mapPlaceToCafe(
    Map<String, dynamic> place, {
    required GeoPoint origin,
    required int index,
  }) {
    final id = place['id'] as String? ?? 'place-$index';
    final displayName =
        (place['displayName'] as Map<String, dynamic>?)?['text'] as String? ??
            'Local Café';
    final shortAddress = place['shortFormattedAddress'] as String?;
    final formattedAddress = place['formattedAddress'] as String? ?? '';
    final address = shortAddress?.isNotEmpty == true
        ? shortAddress!
        : formattedAddress;

    final loc = place['location'] as Map<String, dynamic>? ?? const {};
    final lat = (loc['latitude'] as num?)?.toDouble() ?? origin.latitude;
    final lng = (loc['longitude'] as num?)?.toDouble() ?? origin.longitude;

    final distanceMeters =
        origin.distanceMetersTo(GeoPoint(lat, lng)).round();

    final rating = (place['rating'] as num?)?.toDouble() ?? 4.4;
    final reviewCount = (place['userRatingCount'] as num?)?.toInt() ?? 0;

    final currentHours =
        place['currentOpeningHours'] as Map<String, dynamic>?;
    final regularHours =
        place['regularOpeningHours'] as Map<String, dynamic>?;
    final isOpen = (currentHours?['openNow'] as bool?) ??
        (regularHours?['openNow'] as bool?) ??
        true;

    final weekdayDescriptions =
        (currentHours?['weekdayDescriptions'] as List<dynamic>?)
            ?.cast<String>();
    final hoursLabel = _resolveHoursLabel(isOpen, weekdayDescriptions);

    final rawPhotos = place['photos'] as List<dynamic>? ?? const [];
    final photoUrls = <String>[];
    for (final photo in rawPhotos.take(6)) {
      if (photo is Map<String, dynamic>) {
        final photoName = photo['name'] as String?;
        if (photoName != null && photoName.isNotEmpty) {
          photoUrls.add(
            'https://places.googleapis.com/v1/$photoName/media?maxWidthPx=900&key=$_apiKey',
          );
        }
      }
    }

    final rawReviews = place['reviews'] as List<dynamic>? ?? const [];
    final reviews = <CafeReview>[];
    for (final rawReview in rawReviews.take(5)) {
      if (rawReview is Map<String, dynamic>) {
        final author =
            rawReview['authorAttribution'] as Map<String, dynamic>? ?? const {};
        final textObj = rawReview['text'] as Map<String, dynamic>? ??
            rawReview['originalText'] as Map<String, dynamic>? ??
            const {};
        final reviewText = textObj['text'] as String? ?? '';
        if (reviewText.trim().isEmpty) continue;

        reviews.add(
          CafeReview(
            authorName: author['displayName'] as String? ?? 'Coffee Lover',
            authorPhotoUrl: author['photoUri'] as String?,
            rating: (rawReview['rating'] as num?)?.toDouble() ?? rating,
            relativeTimeDescription:
                rawReview['relativePublishTimeDescription'] as String? ??
                    'Recently',
            text: reviewText.trim(),
          ),
        );
      }
    }

    final editorialSummary =
        (place['editorialSummary'] as Map<String, dynamic>?)?['text']
            as String?;

    final amenities = <CafeAmenity>[
      CafeAmenity.oatMilk,
      if (place['outdoorSeating'] == true) CafeAmenity.outdoorPatio,
      if (place['goodForGroups'] == true) CafeAmenity.bakery,
      if (reviews.any((r) => r.mentionsWorkFriendly)) CafeAmenity.quietWork,
      if (reviews.any((r) => r.text.toLowerCase().contains('pour over')))
        CafeAmenity.pourOver,
    ];

    final neighborhood = _extractNeighborhood(address);

    return Cafe(
      id: id,
      name: displayName,
      neighborhood: neighborhood,
      address: address,
      rating: rating,
      reviewCount: reviewCount,
      distanceMeters: distanceMeters,
      isOpen: isOpen,
      hoursLabel: hoursLabel,
      signatureDrink: editorialSummary ?? 'Specialty Espresso & Filter Brew',
      roastProfile: amenities.map((a) => a.label).join(' • '),
      amenities: amenities,
      latitude: lat,
      longitude: lng,
      mapPosition: const Offset(0.5, 0.5),
      cardTint: _cardPalette[index % _cardPalette.length],
      photoUrls: photoUrls,
      reviews: reviews,
      editorialSummary: editorialSummary,
    );
  }

  String _resolveHoursLabel(bool isOpen, List<String>? weekdayDescriptions) {
    if (weekdayDescriptions != null && weekdayDescriptions.isNotEmpty) {
      final todayIdx = DateTime.now().weekday - 1;
      if (todayIdx >= 0 && todayIdx < weekdayDescriptions.length) {
        final line = weekdayDescriptions[todayIdx];
        final colonIdx = line.indexOf(':');
        if (colonIdx != -1 && colonIdx + 1 < line.length) {
          final hours = line.substring(colonIdx + 1).trim();
          return isOpen ? 'Open • $hours' : 'Closed • $hours';
        }
      }
    }
    return isOpen ? 'Open now' : 'Closed now';
  }

  String _extractNeighborhood(String address) {
    final parts = address.split(',').map((p) => p.trim()).toList();
    if (parts.length >= 2 && parts[1].isNotEmpty) {
      return parts[1];
    }
    return parts.firstOrNull?.isNotEmpty == true ? parts.first : 'Nearby';
  }
}
