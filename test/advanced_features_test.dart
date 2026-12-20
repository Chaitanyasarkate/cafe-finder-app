import 'dart:convert';

import 'package:cafe_finder/core/location/geo_point.dart';
import 'package:cafe_finder/core/storage/in_memory_cafe_local_storage.dart';
import 'package:cafe_finder/core/storage/shared_prefs_cafe_local_storage.dart';
import 'package:cafe_finder/features/ai/data/gemini_cafe_assistant.dart';
import 'package:cafe_finder/features/cafes/data/google_routes_api_client.dart';
import 'package:cafe_finder/features/cafes/data/mock_cafe_data.dart';
import 'package:cafe_finder/features/cafes/data/mock_cafe_repository.dart';
import 'package:cafe_finder/features/cafes/domain/entities/cafe_filter.dart';
import 'package:cafe_finder/features/cafes/domain/entities/cafe_route.dart';
import 'package:cafe_finder/features/cafes/presentation/controllers/cafe_discovery_controller.dart';
import 'package:cafe_finder/features/cafes/presentation/screens/saved_coffee_log_screen.dart';
import 'package:cafe_finder/features/cafes/presentation/utils/cafe_share_helper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_location_service.dart';

void main() {
  group('GeminiCafeAssistant & local caching', () {
    test('parses Gemini review summary and caches it locally per cafe',
        () async {
      var geminiCalls = 0;
      final mockHttp = MockClient((request) async {
        geminiCalls++;
        expect(request.url.toString(), contains('generateContent'));
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {
                      'text': jsonEncode({
                        'whatPeopleLove':
                            'Bergamot pour-overs and fast window-counter Wi-Fi.',
                        'headsUp':
                            'Acoustic seats fill quickly before 10 AM.',
                      }),
                    },
                  ],
                },
              },
            ],
          }),
          200,
        );
      });

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = SharedPrefsCafeLocalStorage(prefs);
      final locationService = FakeLocationService();
      final repository = MockCafeRepository(
        localStorage: storage,
        simulatedDelay: Duration.zero,
      );
      final assistant = GeminiCafeAssistant(
        apiKey: 'test-gemini-key',
        httpClient: mockHttp,
      );

      final controller = CafeDiscoveryController(
        repository: repository,
        localStorage: storage,
        locationService: locationService,
        aiAssistant: assistant,
      );
      await controller.initialize();

      final cafe = controller.allCafes.first;
      final firstSummary = await controller.loadOrGenerateAiSummary(cafe);
      expect(firstSummary.isFromGemini, isTrue);
      expect(firstSummary.whatPeopleLove, contains('Bergamot'));
      expect(geminiCalls, 1);

      // Repeat call hits in-memory cache without another Gemini request.
      final secondSummary = await controller.loadOrGenerateAiSummary(cafe);
      expect(secondSummary, firstSummary);
      expect(geminiCalls, 1);

      // Fresh controller reloads cached summary from SharedPreferences.
      final reloadedController = CafeDiscoveryController(
        repository: repository,
        localStorage: SharedPrefsCafeLocalStorage(prefs),
        locationService: locationService,
        aiAssistant: assistant,
      );
      await reloadedController.loadPersistedRecords();
      final cachedSummary = await reloadedController.loadOrGenerateAiSummary(cafe);
      expect(cachedSummary.whatPeopleLove, firstSummary.whatPeopleLove);
      expect(geminiCalls, 1);

      locationService.dispose();
    });

    test('parses natural-language search query into structured filters',
        () async {
      final parsed = GeminiCafeAssistant.parseLocally(
        'quiet cafes with wifi open now within 5 km rated 4.5+',
      );

      expect(parsed.radius, SearchRadius.fiveKm);
      expect(parsed.minRating, MinimumRating.fourFivePlus);
      expect(parsed.openNowOnly, isTrue);
      expect(parsed.workFriendlyOnly, isTrue);
      expect(parsed.summaryLabel, contains('Work-friendly'));

      final storage = InMemoryCafeLocalStorage();
      final locationService = FakeLocationService();
      final controller = CafeDiscoveryController(
        repository: MockCafeRepository(
          localStorage: storage,
          simulatedDelay: Duration.zero,
        ),
        localStorage: storage,
        locationService: locationService,
      );
      await controller.initialize();

      await controller.submitSmartSearch(
        'quiet cafes with wifi open now within 5 km rated 4.5+',
      );
      expect(controller.filter.radius, SearchRadius.fiveKm);
      expect(controller.filter.minRating, MinimumRating.fourFivePlus);
      expect(controller.filter.openNowOnly, isTrue);
      expect(controller.filter.workFriendlyOnly, isTrue);
      expect(controller.aiFilterNotice, isNotNull);

      locationService.dispose();
    });
  });

  group('Meet in the Middle & Multi-Stop Coffee Crawl', () {
    test('computes geographic midpoint and loads cafes around midpoint',
        () async {
      final storage = InMemoryCafeLocalStorage();
      final locationService = FakeLocationService();
      final controller = CafeDiscoveryController(
        repository: MockCafeRepository(
          localStorage: storage,
          simulatedDelay: Duration.zero,
        ),
        localStorage: storage,
        locationService: locationService,
      );
      await controller.initialize();

      final ok = await controller.applyMeetInMiddle(
        locationA: '37.7700, -122.4300',
        locationB: '37.7900, -122.4100',
      );
      expect(ok, isTrue);
      expect(controller.isMeetInMiddleActive, isTrue);
      expect(controller.midpointLocation!.latitude, closeTo(37.7800, 0.0001));
      expect(controller.midpointLocation!.longitude, closeTo(-122.4200, 0.0001));
      expect(controller.searchCenter, controller.midpointLocation);

      await controller.clearMeetInMiddle();
      expect(controller.isMeetInMiddleActive, isFalse);

      locationService.dispose();
    });

    test('computes multi-stop Coffee Crawl route with intermediates and share links',
        () async {
      final mockHttp = MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['intermediates'], hasLength(1));
        expect(body['travelMode'], 'WALK');

        return http.Response(
          jsonEncode({
            'routes': [
              {
                'distanceMeters': 1420,
                'duration': '1080s',
                'polyline': {'encodedPolyline': '_p~iF~ps|U_ulLnnqC_mqNvxq`@'},
              },
            ],
          }),
          200,
        );
      });

      final routesClient = GoogleRoutesApiClient(
        apiKey: 'test-routes-key',
        httpClient: mockHttp,
      );

      final stops = MockCafeData.nearbyCafes.take(2).toList();
      final route = await routesClient.computeMultiStopRoute(
        routeId: 'crawl_1',
        origin: const GeoPoint(37.7749, -122.4194),
        stops: stops.map((c) => c.coordinates).toList(),
        travelMode: TravelMode.walking,
      );

      expect(route.distanceMeters, 1420);
      expect(route.formattedDuration, '18 min');
      expect(route.polylinePoints, hasLength(3));

      final shareCafeText = CafeShareHelper.buildCafeShareText(
        stops.first,
        tastingNote: 'Crisp cortado',
      );
      expect(shareCafeText, contains('https://www.google.com/maps/search/?api=1'));
      expect(shareCafeText, contains('Crisp cortado'));

      final shareCrawlText = CafeShareHelper.buildCoffeeCrawlShareText(
        stops: stops,
        route: route,
      );
      expect(shareCrawlText, contains('Coffee Crawl Itinerary (2 stops)'));
      expect(shareCrawlText, contains('https://www.google.com/maps/dir/?api=1'));
      expect(shareCrawlText, contains('waypoints='));
    });
  });

  group('Offline My Saved & Coffee Log', () {
    testWidgets(
      'displays saved cafes and tasting notes offline using persisted snapshots',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final storage = SharedPrefsCafeLocalStorage(prefs);
        final locationService = FakeLocationService();
        final repository = MockCafeRepository(
          localStorage: storage,
          simulatedDelay: Duration.zero,
        );

        final onlineController = CafeDiscoveryController(
          repository: repository,
          localStorage: storage,
          locationService: locationService,
        );
        await onlineController.initialize();
        final cafe = onlineController.allCafes.first;
        await onlineController.toggleBookmark(cafe.id, cafe: cafe);
        await onlineController.toggleVisited(cafe.id, cafe: cafe);
        await onlineController.saveTastingNote(
          cafe.id,
          'Offline-persisted Ethiopian tasting note',
          cafe: cafe,
        );

        // Simulate launching offline (0 fetched online cafés).
        final offlineController = CafeDiscoveryController(
          repository: repository,
          localStorage: SharedPrefsCafeLocalStorage(prefs),
          locationService: locationService,
        );
        await offlineController.loadPersistedRecords();
        expect(offlineController.allCafes, isEmpty);
        expect(offlineController.offlineCoffeeLogEntries, hasLength(1));

        await tester.pumpWidget(
          MaterialApp(
            home: SavedCoffeeLogScreen(controller: offlineController),
          ),
        );
        await tester.pump();

        expect(find.text('My Saved & Coffee Log'), findsOneWidget);
        expect(find.text('Offline Ready'), findsOneWidget);
        expect(find.text(cafe.name), findsOneWidget);
        expect(
          find.text('Offline-persisted Ethiopian tasting note'),
          findsOneWidget,
        );

        locationService.dispose();
      },
    );
  });
}
