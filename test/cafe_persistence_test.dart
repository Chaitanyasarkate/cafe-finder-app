import 'package:cafe_finder/core/storage/in_memory_cafe_local_storage.dart';
import 'package:cafe_finder/core/storage/shared_prefs_cafe_local_storage.dart';
import 'package:cafe_finder/features/cafes/data/mock_cafe_repository.dart';
import 'package:cafe_finder/features/cafes/domain/entities/cafe_user_record.dart';
import 'package:cafe_finder/features/cafes/presentation/controllers/cafe_discovery_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_location_service.dart';

void main() {
  group('SharedPrefsCafeLocalStorage', () {
    test('persists bookmarks, visited status, tasting notes, and theme mode',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = SharedPrefsCafeLocalStorage(prefs);

      final record = CafeUserRecord(
        cafeId: 'kettled-oak',
        isBookmarked: true,
        isVisited: true,
        tastingNote: 'Bright bergamot pour-over with honey finish.',
        updatedAt: DateTime(2026, 12, 14, 10, 30),
      );

      await storage.saveUserRecord(record);
      await storage.saveThemeMode(ThemeMode.dark);

      final reloadedStorage = SharedPrefsCafeLocalStorage(prefs);
      final loadedRecords = await reloadedStorage.loadUserRecords();
      final loadedTheme = await reloadedStorage.loadThemeMode();

      expect(loadedRecords['kettled-oak'], isNotNull);
      expect(loadedRecords['kettled-oak']!.isBookmarked, isTrue);
      expect(loadedRecords['kettled-oak']!.isVisited, isTrue);
      expect(
        loadedRecords['kettled-oak']!.tastingNote,
        'Bright bergamot pour-over with honey finish.',
      );
      expect(loadedTheme, ThemeMode.dark);
    });

    test('prunes default/empty records from persistence', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = SharedPrefsCafeLocalStorage(prefs);

      await storage.saveUserRecord(
        const CafeUserRecord(cafeId: 'moss-and-mug', isBookmarked: true),
      );
      expect((await storage.loadUserRecords()).containsKey('moss-and-mug'), isTrue);

      await storage.saveUserRecord(
        const CafeUserRecord(cafeId: 'moss-and-mug'),
      );
      expect((await storage.loadUserRecords()).containsKey('moss-and-mug'), isFalse);
    });
  });

  group('CafeDiscoveryController persistence & filtering', () {
    test('filters by openNow, saved, and query, and persists user edits',
        () async {
      final storage = InMemoryCafeLocalStorage();
      final locationService = FakeLocationService();
      final repository = MockCafeRepository(
        localStorage: storage,
        simulatedDelay: Duration.zero,
      );
      final controller = CafeDiscoveryController(
        repository: repository,
        localStorage: storage,
        locationService: locationService,
      );

      await controller.initialize();
      expect(controller.allCafes.length, 8);
      expect(controller.isLoading, isFalse);

      await controller.toggleBookmark('kettled-oak');
      await controller.toggleVisited('kettled-oak');
      await controller.saveTastingNote('kettled-oak', '  Velvety cortado  ');

      expect(controller.bookmarkedCount, 1);
      expect(controller.visitedCount, 1);
      expect(controller.tastingNoteFor('kettled-oak'), 'Velvety cortado');

      controller.toggleOpenNow();
      expect(controller.filteredCafes.every((c) => c.isOpen), isTrue);

      controller.toggleBookmarkedOnly();
      expect(controller.filteredCafes.map((c) => c.id), ['kettled-oak']);

      controller.updateSearchQuery('velvety');
      expect(controller.filteredCafes.map((c) => c.id), ['kettled-oak']);

      await controller.toggleThemeMode();
      expect(controller.themeMode, ThemeMode.dark);
      expect(await storage.loadThemeMode(), ThemeMode.dark);

      locationService.dispose();
    });
  });
}
