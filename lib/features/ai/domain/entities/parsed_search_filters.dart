import 'package:flutter/foundation.dart';

import '../../../cafes/domain/entities/cafe_filter.dart';

/// Structured filter parameters extracted from a natural-language search query.
@immutable
class ParsedSearchFilters {
  const ParsedSearchFilters({
    required this.searchQuery,
    this.radius,
    this.minRating,
    this.openNowOnly,
    this.workFriendlyOnly,
    this.summaryLabel,
  });

  final String searchQuery;
  final SearchRadius? radius;
  final MinimumRating? minRating;
  final bool? openNowOnly;
  final bool? workFriendlyOnly;
  final String? summaryLabel;
}
