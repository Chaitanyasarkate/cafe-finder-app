import 'package:flutter/foundation.dart';

/// Search radius options passed to Google Places API (New).
enum SearchRadius {
  oneKm(1000, '1 km'),
  twoKm(2000, '2 km'),
  fiveKm(5000, '5 km');

  const SearchRadius(this.meters, this.label);
  final int meters;
  final String label;
}

/// Minimum rating filter options.
enum MinimumRating {
  any(0.0, 'All Ratings'),
  fourPlus(4.0, '4.0+ ★'),
  fourFivePlus(4.5, '4.5+ ★');

  const MinimumRating(this.value, this.label);
  final double value;
  final String label;
}

/// Combined filter state for live Places queries and local client-side filtering.
@immutable
class CafeFilterState {
  const CafeFilterState({
    this.query = '',
    this.radius = SearchRadius.twoKm,
    this.minRating = MinimumRating.any,
    this.openNowOnly = false,
    this.workFriendlyOnly = false,
    this.bookmarkedOnly = false,
    this.visitedOnly = false,
  });

  final String query;
  final SearchRadius radius;
  final MinimumRating minRating;
  final bool openNowOnly;
  final bool workFriendlyOnly;
  final bool bookmarkedOnly;
  final bool visitedOnly;

  bool get hasActiveFilters =>
      query.trim().isNotEmpty ||
      radius != SearchRadius.twoKm ||
      minRating != MinimumRating.any ||
      openNowOnly ||
      workFriendlyOnly ||
      bookmarkedOnly ||
      visitedOnly;

  CafeFilterState copyWith({
    String? query,
    SearchRadius? radius,
    MinimumRating? minRating,
    bool? openNowOnly,
    bool? workFriendlyOnly,
    bool? bookmarkedOnly,
    bool? visitedOnly,
  }) {
    return CafeFilterState(
      query: query ?? this.query,
      radius: radius ?? this.radius,
      minRating: minRating ?? this.minRating,
      openNowOnly: openNowOnly ?? this.openNowOnly,
      workFriendlyOnly: workFriendlyOnly ?? this.workFriendlyOnly,
      bookmarkedOnly: bookmarkedOnly ?? this.bookmarkedOnly,
      visitedOnly: visitedOnly ?? this.visitedOnly,
    );
  }
}
