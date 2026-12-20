import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../cafes/domain/entities/cafe.dart';
import '../../cafes/domain/entities/cafe_filter.dart';
import '../domain/entities/cafe_ai_summary.dart';
import '../domain/entities/parsed_search_filters.dart';

/// Contract for AI-powered café review summarization and natural-language
/// search filter parsing.
abstract interface class CafeAiAssistant {
  Future<CafeAiSummary> summarizeReviews(Cafe cafe);

  Future<ParsedSearchFilters> parseNaturalLanguageSearch(String rawInput);
}

/// Gemini 2.5 Flash implementation with deterministic local heuristic fallback
/// when `GEMINI_API_KEY` is omitted or offline.
class GeminiCafeAssistant implements CafeAiAssistant {
  GeminiCafeAssistant({
    required this._apiKey,
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client();

  final String _apiKey;
  final http.Client _httpClient;

  static const String _modelEndpoint =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent';

  @override
  Future<CafeAiSummary> summarizeReviews(Cafe cafe) async {
    if (_apiKey.trim().isNotEmpty && cafe.reviews.isNotEmpty) {
      try {
        final prompt = _buildReviewPrompt(cafe);
        final jsonMap = await _generateStructuredJson(prompt);
        final love = (jsonMap['whatPeopleLove'] as String?)?.trim();
        final headsUp = (jsonMap['headsUp'] as String?)?.trim();

        if (love != null &&
            love.isNotEmpty &&
            headsUp != null &&
            headsUp.isNotEmpty) {
          return CafeAiSummary(
            cafeId: cafe.id,
            whatPeopleLove: love,
            headsUp: headsUp,
            generatedAt: DateTime.now(),
            isFromGemini: true,
          );
        }
      } catch (_) {
        // Fall back to deterministic local synthesis below.
      }
    }

    return _buildLocalReviewSummary(cafe);
  }

  @override
  Future<ParsedSearchFilters> parseNaturalLanguageSearch(String rawInput) async {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) {
      return const ParsedSearchFilters(searchQuery: '');
    }

    if (_apiKey.trim().isNotEmpty && _looksNaturalLanguage(trimmed)) {
      try {
        final prompt = _buildFilterPrompt(trimmed);
        final jsonMap = await _generateStructuredJson(prompt);

        final radiusMeters = (jsonMap['radiusMeters'] as num?)?.toInt();
        final minRatingVal = (jsonMap['minRating'] as num?)?.toDouble();
        final openNow = jsonMap['openNowOnly'] as bool?;
        final workFriendly = jsonMap['workFriendlyOnly'] as bool?;
        final query = (jsonMap['searchQuery'] as String?)?.trim() ?? '';

        final radius = switch (radiusMeters) {
          1000 => SearchRadius.oneKm,
          2000 => SearchRadius.twoKm,
          5000 => SearchRadius.fiveKm,
          _ => null,
        };
        final rating = minRatingVal == null
            ? null
            : minRatingVal >= 4.5
                ? MinimumRating.fourFivePlus
                : minRatingVal >= 4.0
                    ? MinimumRating.fourPlus
                    : null;

        return ParsedSearchFilters(
          searchQuery: query,
          radius: radius,
          minRating: rating,
          openNowOnly: openNow,
          workFriendlyOnly: workFriendly,
          summaryLabel: _formatSummaryLabel(
            query: query,
            radius: radius,
            rating: rating,
            openNow: openNow ?? false,
            workFriendly: workFriendly ?? false,
          ),
        );
      } catch (_) {
        // Fall through to deterministic local parser.
      }
    }

    return parseLocally(trimmed);
  }

  Future<Map<String, dynamic>> _generateStructuredJson(String prompt) async {
    final uri = Uri.parse('$_modelEndpoint?key=$_apiKey');
    final response = await _httpClient.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': prompt},
            ],
          },
        ],
        'generationConfig': {
          'temperature': 0.2,
          'responseMimeType': 'application/json',
        },
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Gemini API error (${response.statusCode})');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List<dynamic>? ?? const [];
    if (candidates.isEmpty) throw Exception('No Gemini candidates returned');

    final content =
        (candidates.first as Map<String, dynamic>)['content']
            as Map<String, dynamic>?;
    final parts = content?['parts'] as List<dynamic>? ?? const [];
    if (parts.isEmpty) throw Exception('Empty Gemini response parts');

    final rawText = (parts.first as Map<String, dynamic>)['text'] as String?;
    if (rawText == null || rawText.trim().isEmpty) {
      throw Exception('Blank Gemini response');
    }

    final parsed = jsonDecode(rawText);
    if (parsed is Map<String, dynamic>) {
      return parsed;
    }
    throw Exception('Unexpected Gemini JSON format');
  }

  String _buildReviewPrompt(Cafe cafe) {
    final reviewBlock = cafe.reviews
        .take(5)
        .map((r) => '- (${r.rating}★) ${r.text}')
        .join('\n');

    return '''
Summarize customer reviews for the café "${cafe.name}" (${cafe.rating}★, ${cafe.reviewCount} reviews).
Return strict JSON with exactly two concise string fields (1-2 short sentences each, plain text):
{
  "whatPeopleLove": "...",
  "headsUp": "..."
}
Editorial summary: ${cafe.editorialSummary ?? 'N/A'}
Reviews:
$reviewBlock
''';
  }

  String _buildFilterPrompt(String input) {
    return '''
Parse this café finder search query into structured filters.
Return strict JSON with these keys:
{
  "searchQuery": "remaining neighborhood, café name, or drink keywords (empty string if only filters)",
  "radiusMeters": 1000 or 2000 or 5000 or null,
  "minRating": 4.0 or 4.5 or null,
  "openNowOnly": true or false,
  "workFriendlyOnly": true or false
}
User query: "$input"
''';
  }

  bool _looksNaturalLanguage(String input) {
    final lower = input.toLowerCase();
    return lower.contains(' ') &&
        (lower.contains('open') ||
            lower.contains('wifi') ||
            lower.contains('wi-fi') ||
            lower.contains('quiet') ||
            lower.contains('work') ||
            lower.contains('laptop') ||
            lower.contains('km') ||
            lower.contains('near') ||
            lower.contains('with') ||
            lower.contains('rated') ||
            lower.contains('4.'));
  }

  static ParsedSearchFilters parseLocally(String rawInput) {
    var working = rawInput.trim();
    final lower = working.toLowerCase();

    SearchRadius? radius;
    if (RegExp(r'\b1\s*km\b').hasMatch(lower)) {
      radius = SearchRadius.oneKm;
    } else if (RegExp(r'\b2\s*km\b').hasMatch(lower)) {
      radius = SearchRadius.twoKm;
    } else if (RegExp(r'\b5\s*km\b').hasMatch(lower)) {
      radius = SearchRadius.fiveKm;
    }

    MinimumRating? minRating;
    if (RegExp(r'4\.5\+?').hasMatch(lower)) {
      minRating = MinimumRating.fourFivePlus;
    } else if (RegExp(r'\b4(\.0)?\+?\b').hasMatch(lower)) {
      minRating = MinimumRating.fourPlus;
    }

    final openNow = RegExp(r'\bopen(\s+now)?\b').hasMatch(lower);
    final workFriendly = RegExp(
      r'\b(wifi|wi-fi|laptop|quiet|work|working|study|outlets|remote)\b',
    ).hasMatch(lower);

    // Strip parsed filter phrases cleanly to leave place/café keywords.
    working = working
        .replaceAll(
          RegExp(
            r'\b(within\s+)?[125]\s*km\b',
            caseSensitive: false,
          ),
          ' ',
        )
        .replaceAll(
          RegExp(
            r'\b(rated\s+)?4(\.5|\.0)?\+?\s*(stars?|★)?\b',
            caseSensitive: false,
          ),
          ' ',
        )
        .replaceAll(
          RegExp(r'\bopen(\s+now)?\b', caseSensitive: false),
          ' ',
        )
        .replaceAll(
          RegExp(
            r'\b(work[\s-]?friendly|with\s+wifi|with\s+wi-fi|good\s+for\s+work|quiet\s+cafes?|cafes?|coffee\s+shops?|spots?|places?|near|around|with|and|for)\b',
            caseSensitive: false,
          ),
          ' ',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    return ParsedSearchFilters(
      searchQuery: working,
      radius: radius,
      minRating: minRating,
      openNowOnly: openNow ? true : null,
      workFriendlyOnly: workFriendly ? true : null,
      summaryLabel: _formatSummaryLabel(
        query: working,
        radius: radius,
        rating: minRating,
        openNow: openNow,
        workFriendly: workFriendly,
      ),
    );
  }

  static String? _formatSummaryLabel({
    required String query,
    required SearchRadius? radius,
    required MinimumRating? rating,
    required bool openNow,
    required bool workFriendly,
  }) {
    final parts = <String>[
      if (workFriendly) 'Work-friendly',
      if (openNow) 'Open now',
      if (rating != null) rating.label,
      if (radius != null) radius.label,
      if (query.isNotEmpty) '"$query"',
    ];
    if (parts.isEmpty) return null;
    return 'AI Filter: ${parts.join(' • ')}';
  }

  CafeAiSummary _buildLocalReviewSummary(Cafe cafe) {
    final workKw = cafe.matchedWorkKeywords;
    final hasWorkPraise = workKw.isNotEmpty;

    final loveParts = <String>[
      'Praised for ${cafe.signatureDrink.toLowerCase()}',
      if (hasWorkPraise) 'plus reliable ${workKw.take(2).join(' & ')}',
      if (cafe.amenities.contains(CafeAmenity.outdoorPatio))
        'and inviting patio seating',
    ];
    final love =
        '${loveParts.join(' ')} (${cafe.rating.toStringAsFixed(1)}★ across ${cafe.reviewCount} reviews).';

    final headsUp = !cafe.isOpen
        ? '${cafe.hoursLabel}; plan an earlier morning stop or bookmark for later.'
        : hasWorkPraise
            ? 'Window & outlet tables fill up quickly mid-morning—arrive before 10 AM for the best seats.'
            : 'Lively espresso bar energy; great for catch-ups, though seating can feel brisk for long laptop calls.';

    return CafeAiSummary(
      cafeId: cafe.id,
      whatPeopleLove: love,
      headsUp: headsUp,
      generatedAt: DateTime.now(),
      isFromGemini: false,
    );
  }
}
