import 'package:flutter/foundation.dart';

/// Top review returned by Google Places API (New).
@immutable
class CafeReview {
  const CafeReview({
    required this.authorName,
    required this.rating,
    required this.relativeTimeDescription,
    required this.text,
    this.authorPhotoUrl,
  });

  final String authorName;
  final double rating;
  final String relativeTimeDescription;
  final String text;
  final String? authorPhotoUrl;

  static const List<String> workFriendlyKeywords = [
    'wifi',
    'wi-fi',
    'laptop',
    'work',
    'working',
    'study',
    'studying',
    'quiet',
    'outlet',
    'outlets',
    'plug',
    'remote',
    'focus',
    'desk',
    'coworking',
  ];

  List<String> get matchedWorkKeywords {
    final lower = text.toLowerCase();
    return workFriendlyKeywords
        .where((kw) => lower.contains(kw))
        .toList(growable: false);
  }

  bool get mentionsWorkFriendly => matchedWorkKeywords.isNotEmpty;
}
