import 'package:cafe_finder/app/app.dart';
import 'package:cafe_finder/core/location/location_service.dart';
import 'package:cafe_finder/core/storage/in_memory_cafe_local_storage.dart';
import 'package:cafe_finder/features/cafes/data/mock_cafe_repository.dart';
import 'package:cafe_finder/features/cafes/presentation/controllers/cafe_discovery_controller.dart';
import 'package:cafe_finder/features/cafes/presentation/widgets/cafe_card.dart';
import 'package:cafe_finder/features/cafes/presentation/widgets/cafe_card_shimmer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_location_service.dart';

void main() {
  Future<void> pumpTransition(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }

  testWidgets(
    'renders shimmer, permission fallback, filters, Gemini digest, carousel, crawl, and saved log',
    (tester) async {
      final storage = InMemoryCafeLocalStorage();
      final locationService = FakeLocationService(
        initialResolution: const LocationResolution(
          coordinates: LocationService.defaultFallbackLocation,
          status: LocationAccessStatus.denied,
          isFallback: true,
          statusMessage: 'Location permission denied.',
        ),
      );
      final repository = MockCafeRepository(
        localStorage: storage,
        simulatedDelay: const Duration(milliseconds: 250),
      );
      final controller = CafeDiscoveryController(
        repository: repository,
        localStorage: storage,
        locationService: locationService,
      );

      final loadFuture = controller.initialize();

      await tester.pumpWidget(
        CafeFinderApp(
          controller: controller,
          mapBuilder: (_) => const ColoredBox(color: Color(0xFFF3ECE1)),
        ),
      );
      await tester.pump();

      expect(find.byType(CafeCardShimmer), findsWidgets);
      expect(find.text('Recenter'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 300));
      await loadFuture;
      await pumpTransition(tester);

      expect(find.text('Location permission denied.'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.byType(CafeCardShimmer), findsNothing);
      expect(find.byType(CafeCard), findsWidgets);

      // Toggle Light -> Dark theme.
      await tester.tap(find.byTooltip('Switch to Dark theme'));
      await pumpTransition(tester);
      expect(controller.isDarkMode, isTrue);

      // Verify Meet in Middle & Coffee Crawl chips are visible, then scroll to Work-Friendly.
      expect(find.text('Meet in Middle'), findsOneWidget);
      expect(find.text('Coffee Crawl'), findsOneWidget);
      await tester.drag(find.byType(ListView).first, const Offset(-320, 0));
      await pumpTransition(tester);

      await tester.tap(find.text('Work-Friendly'));
      await pumpTransition(tester);
      expect(
        controller.filteredCafes.every((c) => c.isWorkFriendly),
        isTrue,
      );

      // Open detail sheet for Kettled Oak Roasters.
      await tester.tap(find.text('Kettled Oak Roasters').first);
      await pumpTransition(tester);

      // Verify carousel, Gemini digest ("What People Love" / "Heads Up"), travel mode, and crawl toggle.
      expect(find.byType(PageView), findsOneWidget);
      expect(find.text('Gemini Review Digest'), findsOneWidget);
      expect(find.text('What People Love'), findsOneWidget);
      expect(find.text('Heads Up'), findsOneWidget);
      expect(find.text('Directions & Travel Mode'), findsOneWidget);

      await tester.tap(find.text('+ Crawl'));
      await pumpTransition(tester);
      expect(controller.crawlStops, hasLength(1));

      // Bookmark & save tasting note.
      await tester.tap(find.text('Save'));
      await pumpTransition(tester);
      expect(controller.bookmarkedCount, 1);

      await tester.scrollUntilVisible(
        find.text('Personal Tasting Notes'),
        220,
        scrollable: find.byType(Scrollable).last,
      );
      await pumpTransition(tester);

      await tester.enterText(
        find.byType(TextField).last,
        'Fast wifi and bright Ethiopian pour-over.',
      );
      await tester.pump();
      await tester.tap(find.text('Save Tasting Note'));
      await pumpTransition(tester);

      expect(
        controller.tastingNoteFor('kettled-oak'),
        'Fast wifi and bright Ethiopian pour-over.',
      );

      locationService.dispose();
    },
  );
}
