import 'package:material_ui/material_ui.dart';

import '../../../../core/location/geo_point.dart';
import 'cafe_review.dart';

/// Specialty amenities and brewing styles offered by a café.
enum CafeAmenity {
  pourOver('Pour Over'),
  quietWork('Quiet Work'),
  roastery('In-House Roaster'),
  outdoorPatio('Outdoor Seating'),
  oatMilk('Specialty Espresso'),
  bakery('Bakery & Pastries');

  const CafeAmenity(this.label);
  final String label;
}

/// Core immutable café entity populated from Google Places API (New) or fallback preview data.
@immutable
class Cafe {
  const Cafe({
    required this.id,
    required this.name,
    required this.neighborhood,
    required this.address,
    required this.rating,
    required this.reviewCount,
    required this.distanceMeters,
    required this.isOpen,
    required this.hoursLabel,
    required this.signatureDrink,
    required this.roastProfile,
    required this.amenities,
    required this.latitude,
    required this.longitude,
    required this.mapPosition,
    required this.cardTint,
    this.photoUrls = const [],
    this.reviews = const [],
    this.editorialSummary,
  });

  final String id;
  final String name;
  final String neighborhood;
  final String address;
  final double rating;
  final int reviewCount;
  final int distanceMeters;
  final bool isOpen;
  final String hoursLabel;
  final String signatureDrink;
  final String roastProfile;
  final List<CafeAmenity> amenities;
  final double latitude;
  final double longitude;
  final Offset mapPosition;
  final Color cardTint;
  final List<String> photoUrls;
  final List<CafeReview> reviews;
  final String? editorialSummary;

  GeoPoint get coordinates => GeoPoint(latitude, longitude);

  String get formattedDistance {
    if (distanceMeters < 1000) {
      return '$distanceMeters m';
    }
    final km = distanceMeters / 1000.0;
    return '${km.toStringAsFixed(1)} km';
  }

  String get walkingEstimate {
    final minutes = (distanceMeters / 80).ceil().clamp(1, 90);
    return '$minutes min walk';
  }

  /// Extracts work-friendly keywords mentioned across Google reviews or editorial summary.
  List<String> get matchedWorkKeywords {
    final found = <String>{};
    for (final review in reviews) {
      found.addAll(review.matchedWorkKeywords);
    }
    final summary = editorialSummary?.toLowerCase() ?? '';
    for (final kw in CafeReview.workFriendlyKeywords) {
      if (summary.contains(kw)) {
        found.add(kw);
      }
    }
    return found.toList(growable: false);
  }

  bool get isWorkFriendly =>
      matchedWorkKeywords.isNotEmpty ||
      amenities.contains(CafeAmenity.quietWork);

  Cafe copyWith({
    int? distanceMeters,
    List<String>? photoUrls,
    List<CafeReview>? reviews,
  }) {
    return Cafe(
      id: id,
      name: name,
      neighborhood: neighborhood,
      address: address,
      rating: rating,
      reviewCount: reviewCount,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      isOpen: isOpen,
      hoursLabel: hoursLabel,
      signatureDrink: signatureDrink,
      roastProfile: roastProfile,
      amenities: amenities,
      latitude: latitude,
      longitude: longitude,
      mapPosition: mapPosition,
      cardTint: cardTint,
      photoUrls: photoUrls ?? this.photoUrls,
      reviews: reviews ?? this.reviews,
      editorialSummary: editorialSummary,
    );
  }
}
