import 'package:material_ui/material_ui.dart';

import '../../features/ai/domain/entities/cafe_ai_summary.dart';
import '../../features/cafes/domain/entities/cafe_user_record.dart';

/// Persistence boundary for user-owned café metadata (bookmarks, visited status,
/// personal tasting notes, offline snapshots), cached AI summaries, and theme.
abstract interface class CafeLocalStorage {
  Future<Map<String, CafeUserRecord>> loadUserRecords();

  Future<void> saveUserRecord(CafeUserRecord record);

  Future<Map<String, CafeAiSummary>> loadAiSummaries();

  Future<void> saveAiSummary(CafeAiSummary summary);

  Future<ThemeMode?> loadThemeMode();

  Future<void> saveThemeMode(ThemeMode mode);
}
