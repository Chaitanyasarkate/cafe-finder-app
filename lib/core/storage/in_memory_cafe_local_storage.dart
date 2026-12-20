import 'package:material_ui/material_ui.dart';

import '../../features/ai/domain/entities/cafe_ai_summary.dart';
import '../../features/cafes/domain/entities/cafe_user_record.dart';
import 'cafe_local_storage.dart';

/// Fast, deterministic [CafeLocalStorage] for tests and offline previews.
class InMemoryCafeLocalStorage implements CafeLocalStorage {
  InMemoryCafeLocalStorage({
    Map<String, CafeUserRecord>? initialRecords,
    Map<String, CafeAiSummary>? initialSummaries,
    ThemeMode? initialThemeMode,
  })  : _records = Map<String, CafeUserRecord>.from(initialRecords ?? {}),
        _summaries = Map<String, CafeAiSummary>.from(initialSummaries ?? {}),
        _themeMode = initialThemeMode;

  final Map<String, CafeUserRecord> _records;
  final Map<String, CafeAiSummary> _summaries;
  ThemeMode? _themeMode;

  @override
  Future<Map<String, CafeUserRecord>> loadUserRecords() async {
    return Map<String, CafeUserRecord>.unmodifiable(_records);
  }

  @override
  Future<void> saveUserRecord(CafeUserRecord record) async {
    if (record.isDefault) {
      _records.remove(record.cafeId);
    } else {
      _records[record.cafeId] = record;
    }
  }

  @override
  Future<Map<String, CafeAiSummary>> loadAiSummaries() async {
    return Map<String, CafeAiSummary>.unmodifiable(_summaries);
  }

  @override
  Future<void> saveAiSummary(CafeAiSummary summary) async {
    _summaries[summary.cafeId] = summary;
  }

  @override
  Future<ThemeMode?> loadThemeMode() async => _themeMode;

  @override
  Future<void> saveThemeMode(ThemeMode mode) async {
    _themeMode = mode;
  }
}
