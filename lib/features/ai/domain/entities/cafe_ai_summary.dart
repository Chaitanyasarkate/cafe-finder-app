import 'package:flutter/foundation.dart';

/// Locally cached AI summary of a café's reviews.
@immutable
class CafeAiSummary {
  const CafeAiSummary({
    required this.cafeId,
    required this.whatPeopleLove,
    required this.headsUp,
    required this.generatedAt,
    this.isFromGemini = false,
  });

  final String cafeId;
  final String whatPeopleLove;
  final String headsUp;
  final DateTime generatedAt;
  final bool isFromGemini;

  Map<String, dynamic> toJson() {
    return {
      'cafeId': cafeId,
      'whatPeopleLove': whatPeopleLove,
      'headsUp': headsUp,
      'generatedAt': generatedAt.toIso8601String(),
      'isFromGemini': isFromGemini,
    };
  }

  factory CafeAiSummary.fromJson(Map<String, dynamic> json) {
    return CafeAiSummary(
      cafeId: json['cafeId'] as String? ?? '',
      whatPeopleLove: json['whatPeopleLove'] as String? ?? '',
      headsUp: json['headsUp'] as String? ?? '',
      generatedAt:
          DateTime.tryParse(json['generatedAt'] as String? ?? '') ??
              DateTime.now(),
      isFromGemini: json['isFromGemini'] as bool? ?? false,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CafeAiSummary &&
        other.cafeId == cafeId &&
        other.whatPeopleLove == whatPeopleLove &&
        other.headsUp == headsUp &&
        other.isFromGemini == isFromGemini;
  }

  @override
  int get hashCode =>
      Object.hash(cafeId, whatPeopleLove, headsUp, isFromGemini);
}
