import 'package:material_ui/material_ui.dart';

import 'cafe.dart';

/// Lightweight offline snapshot stored alongside user bookmarks/notes so
/// "My Saved & Coffee Log" remains complete without network access.
@immutable
class SavedCafeSnapshot {
  const SavedCafeSnapshot({
    required this.name,
    required this.neighborhood,
    required this.address,
    required this.rating,
    required this.reviewCount,
    required this.latitude,
    required this.longitude,
    required this.signatureDrink,
    required this.cardTintValue,
  });

  final String name;
  final String neighborhood;
  final String address;
  final double rating;
  final int reviewCount;
  final double latitude;
  final double longitude;
  final String signatureDrink;
  final int cardTintValue;

  factory SavedCafeSnapshot.fromCafe(Cafe cafe) {
    return SavedCafeSnapshot(
      name: cafe.name,
      neighborhood: cafe.neighborhood,
      address: cafe.address,
      rating: cafe.rating,
      reviewCount: cafe.reviewCount,
      latitude: cafe.latitude,
      longitude: cafe.longitude,
      signatureDrink: cafe.signatureDrink,
      cardTintValue: cafe.cardTint.toARGB32(),
    );
  }

  Cafe toCafe(String cafeId) {
    return Cafe(
      id: cafeId,
      name: name,
      neighborhood: neighborhood,
      address: address,
      rating: rating,
      reviewCount: reviewCount,
      distanceMeters: 0,
      isOpen: true,
      hoursLabel: 'Saved offline',
      signatureDrink: signatureDrink,
      roastProfile: 'Offline Coffee Log Entry',
      amenities: const [],
      latitude: latitude,
      longitude: longitude,
      mapPosition: const Offset(0.5, 0.5),
      cardTint: Color(cardTintValue),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'neighborhood': neighborhood,
      'address': address,
      'rating': rating,
      'reviewCount': reviewCount,
      'latitude': latitude,
      'longitude': longitude,
      'signatureDrink': signatureDrink,
      'cardTintValue': cardTintValue,
    };
  }

  factory SavedCafeSnapshot.fromJson(Map<String, dynamic> json) {
    return SavedCafeSnapshot(
      name: json['name'] as String? ?? 'Saved Café',
      neighborhood: json['neighborhood'] as String? ?? '',
      address: json['address'] as String? ?? '',
      rating: (json['rating'] as num?)?.toDouble() ?? 4.5,
      reviewCount: (json['reviewCount'] as num?)?.toInt() ?? 0,
      latitude: (json['latitude'] as num?)?.toDouble() ?? 37.7749,
      longitude: (json['longitude'] as num?)?.toDouble() ?? -122.4194,
      signatureDrink:
          json['signatureDrink'] as String? ?? 'Specialty Espresso',
      cardTintValue: (json['cardTintValue'] as num?)?.toInt() ?? 0xFF4A2C20,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SavedCafeSnapshot &&
        other.name == name &&
        other.address == address &&
        other.latitude == latitude &&
        other.longitude == longitude;
  }

  @override
  int get hashCode => Object.hash(name, address, latitude, longitude);
}

/// Persisted user-specific state for a given café.
@immutable
class CafeUserRecord {
  const CafeUserRecord({
    required this.cafeId,
    this.isBookmarked = false,
    this.isVisited = false,
    this.tastingNote = '',
    this.updatedAt,
    this.snapshot,
  });

  final String cafeId;
  final bool isBookmarked;
  final bool isVisited;
  final String tastingNote;
  final DateTime? updatedAt;
  final SavedCafeSnapshot? snapshot;

  bool get hasTastingNote => tastingNote.trim().isNotEmpty;

  bool get isDefault => !isBookmarked && !isVisited && !hasTastingNote;

  CafeUserRecord copyWith({
    bool? isBookmarked,
    bool? isVisited,
    String? tastingNote,
    DateTime? updatedAt,
    SavedCafeSnapshot? snapshot,
  }) {
    return CafeUserRecord(
      cafeId: cafeId,
      isBookmarked: isBookmarked ?? this.isBookmarked,
      isVisited: isVisited ?? this.isVisited,
      tastingNote: tastingNote ?? this.tastingNote,
      updatedAt: updatedAt ?? this.updatedAt,
      snapshot: snapshot ?? this.snapshot,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'cafeId': cafeId,
      'isBookmarked': isBookmarked,
      'isVisited': isVisited,
      'tastingNote': tastingNote,
      'updatedAt': updatedAt?.toIso8601String(),
      if (snapshot != null) 'snapshot': snapshot!.toJson(),
    };
  }

  factory CafeUserRecord.fromJson(Map<String, dynamic> json) {
    final rawDate = json['updatedAt'] as String?;
    final rawSnap = json['snapshot'];
    return CafeUserRecord(
      cafeId: json['cafeId'] as String? ?? '',
      isBookmarked: json['isBookmarked'] as bool? ?? false,
      isVisited: json['isVisited'] as bool? ?? false,
      tastingNote: json['tastingNote'] as String? ?? '',
      updatedAt: rawDate != null ? DateTime.tryParse(rawDate) : null,
      snapshot: rawSnap is Map<String, dynamic>
          ? SavedCafeSnapshot.fromJson(rawSnap)
          : null,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CafeUserRecord &&
        other.cafeId == cafeId &&
        other.isBookmarked == isBookmarked &&
        other.isVisited == isVisited &&
        other.tastingNote == tastingNote &&
        other.updatedAt == updatedAt &&
        other.snapshot == snapshot;
  }

  @override
  int get hashCode =>
      Object.hash(cafeId, isBookmarked, isVisited, tastingNote, updatedAt, snapshot);
}
