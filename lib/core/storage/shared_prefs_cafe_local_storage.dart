import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/ai/domain/entities/cafe_ai_summary.dart';
import '../../features/cafes/domain/entities/cafe_user_record.dart';
import 'cafe_local_storage.dart';

/// [CafeLocalStorage] backed by [SharedPreferences] using JSON serialization.
class SharedPrefsCafeLocalStorage implements CafeLocalStorage {
  SharedPrefsCafeLocalStorage(this._prefs);

  final SharedPreferences _prefs;

  static const String _recordsKey = 'cafe_finder_user_records_v1';
  static const String _summariesKey = 'cafe_finder_ai_summaries_v1';
  static const String _themeModeKey = 'cafe_finder_theme_mode_v1';

  @override
  Future<Map<String, CafeUserRecord>> loadUserRecords() async {
    final raw = _prefs.getString(_recordsKey);
    if (raw == null || raw.isEmpty) {
      return {};
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return {};

      final result = <String, CafeUserRecord>{};
      for (final entry in decoded.entries) {
        final value = entry.value;
        if (value is Map<String, dynamic>) {
          final record = CafeUserRecord.fromJson(value);
          if (record.cafeId.isNotEmpty && !record.isDefault) {
            result[record.cafeId] = record;
          }
        }
      }
      return result;
    } catch (_) {
      return {};
    }
  }

  @override
  Future<void> saveUserRecord(CafeUserRecord record) async {
    final current = await loadUserRecords();
    if (record.isDefault) {
      current.remove(record.cafeId);
    } else {
      current[record.cafeId] = record;
    }

    final serialized = <String, dynamic>{
      for (final entry in current.entries) entry.key: entry.value.toJson(),
    };
    await _prefs.setString(_recordsKey, jsonEncode(serialized));
  }

  @override
  Future<Map<String, CafeAiSummary>> loadAiSummaries() async {
    final raw = _prefs.getString(_summariesKey);
    if (raw == null || raw.isEmpty) {
      return {};
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return {};

      final result = <String, CafeAiSummary>{};
      for (final entry in decoded.entries) {
        final value = entry.value;
        if (value is Map<String, dynamic>) {
          final summary = CafeAiSummary.fromJson(value);
          if (summary.cafeId.isNotEmpty) {
            result[summary.cafeId] = summary;
          }
        }
      }
      return result;
    } catch (_) {
      return {};
    }
  }

  @override
  Future<void> saveAiSummary(CafeAiSummary summary) async {
    final current = await loadAiSummaries();
    current[summary.cafeId] = summary;

    final serialized = <String, dynamic>{
      for (final entry in current.entries) entry.key: entry.value.toJson(),
    };
    await _prefs.setString(_summariesKey, jsonEncode(serialized));
  }

  @override
  Future<ThemeMode?> loadThemeMode() async {
    final raw = _prefs.getString(_themeModeKey);
    return switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
      _ => null,
    };
  }

  @override
  Future<void> saveThemeMode(ThemeMode mode) async {
    await _prefs.setString(_themeModeKey, mode.name);
  }
}
