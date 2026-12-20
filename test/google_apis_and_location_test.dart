import 'dart:convert';

import 'package:cafe_finder/core/location/geo_point.dart';
import 'package:cafe_finder/core/location/location_service.dart';
import 'package:cafe_finder/core/storage/in_memory_cafe_local_storage.dart';
import 'package:cafe_finder/features/cafes/data/google_cafe_repository.dart';
import 'package:cafe_finder/features/cafes/data/google_places_api_client.dart';
import 'package:cafe_finder/features/cafes/data/google_routes_api_client.dart';
import 'package:cafe_finder/features/cafes/data/mock_cafe_repository.dart';
import 'package:cafe_finder/features/cafes/domain/entities/cafe_filter.dart';
import 'package:cafe_finder/features/cafes/domain/entities/cafe_route.dart';
import 'package:cafe_finder/features/cafes/presentation/controllers/cafe_discovery_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'fake_location_service.dart';

void main() {
  group('GooglePlacesApiClient', () {
    test('parses Places API (New) payload including photos and reviews',
        () async {
      final mockHttp = MockClient((request) async {
        expect(request.method, 'POST');
        expect(
          request.url.toString(),
          'https://places.googleapis.com/v1/places:searchNearby',
        );
        expect(request.headers['X-Goog-Api-Key'], 'test-key');
        expect(request.headers['X-Goog-FieldMask'], isNotEmpty);

        final payload = jsonDecode(request.body) as Map<String, dynamic>;
        expect(payload['includedTypes'], ['cafe']);
        final restriction =
            payload['locationRestriction'] as Map<String, dynamic>;
        final circle = restriction['circle'] as Map<String, dynamic>;
        final center = circle['center'] as Map<String, dynamic>;
        expect(center['latitude'], 37.7749);
        expect(center['longitude'], -122.4194);

        return http.Response(
          jsonEncode({
            'places': [
              {
                'id': 'place-123',
                'displayName': {'text': 'Sightglass Roasters'},
                'shortFormattedAddress': '270 7th St, San Francisco',
                'location': {'latitude': 37.7769, 'longitude': -122.4085},
                'rating': 4.7,
                'userRatingCount': 1240,
                'currentOpeningHours': {
                  'openNow': true,
                  'weekdayDescriptions': ['Monday: 7:00 AM - 5:00 PM'],
                },
                'editorialSummary': {
                  'text': 'Industrial coffee roaster with loft seating.',
                },
                'outdoorSeating': true,
                'photos': [
                  {'name': 'places/place-123/photos/abc'},
                ],
                'reviews': [
                  {
                    'rating': 5,
                    'relativePublishTimeDescription': 'a week ago',
                    'text': {'text': 'Great wifi and quiet upstairs seating for laptop work.'},
                    'authorAttribution': {'displayName': 'Alex'},
                  },
                ],
              },
            ],
          }),
          200,
        );
      });

      final client = GooglePlacesApiClient(
        apiKey: 'test-key',
        httpClient: mockHttp,
      );

      final cafes = await client.searchNearby(
        center: const GeoPoint(37.7749, -122.4194),
        radiusMeters: 2000,
      );

      expect(cafes, hasLength(1));
      final cafe = cafes.first;
      expect(cafe.id, 'place-123');
      expect(cafe.name, 'Sightglass Roasters');
      expect(cafe.isOpen, isTrue);
      expect(cafe.photoUrls.single, contains('places/place-123/photos/abc/media'));
      expect(cafe.reviews.single.authorName, 'Alex');
      expect(cafe.isWorkFriendly, isTrue);
      expect(cafe.matchedWorkKeywords, containsAll(['wifi', 'laptop', 'quiet', 'work']));
    });
  });

  group('GoogleRoutesApiClient & PolylineCodec', () {
    test('decodes encoded polyline and parses Routes API response', () async {
      final decoded = PolylineCodec.decode('_p~iF~ps|U_ulLnnqC_mqNvxq`@');
      expect(decoded, hasLength(3));
      expect(decoded.first.latitude, closeTo(38.5, 0.001));
      expect(decoded.first.longitude, closeTo(-120.2, 0.001));

      final mockHttp = MockClient((request) async {
        expect(request.url.path, contains('directions/v2:computeRoutes'));
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['travelMode'], 'WALK');

        return http.Response(
          jsonEncode({
            'routes': [
              {
                'distanceMeters': 650,
                'duration': '480s',
                'polyline': {
                  'encodedPolyline': '_p~iF~ps|U_ulLnnqC',
                },
              },
            ],
          }),
          200,
        );
      });

      final client = GoogleRoutesApiClient(
        apiKey: 'test-key',
        httpClient: mockHttp,
      );

      final route = await client.computeRoute(
        cafeId: 'place-123',
        origin: const GeoPoint(37.7749, -122.4194),
        destination: const GeoPoint(37.7769, -122.4085),
        travelMode: TravelMode.walking,
      );

      expect(route.distanceMeters, 650);
      expect(route.durationSeconds, 480);
      expect(route.formattedDuration, '8 min');
      expect(route.polylinePoints, hasLength(2));
      expect(route.isApproximate, isFalse);
    });
  });

  group('CafeDiscoveryController live GPS, filters, and route modes', () {
    test('handles permission denial fallback, retry, filters, and travel modes',
        () async {
      final locationService = FakeLocationService(
        initialResolution: const LocationResolution(
          coordinates: LocationService.defaultFallbackLocation,
          status: LocationAccessStatus.denied,
          isFallback: true,
          statusMessage: 'Location permission denied.',
        ),
      );
      final storage = InMemoryCafeLocalStorage();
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
      expect(controller.isFallbackLocation, isTrue);
      expect(controller.locationNotice, 'Location permission denied.');
      expect(controller.allCafes, isNotEmpty);

      // Simulate user granting permission and retrying
      locationService.setResolution(
        const LocationResolution(
          coordinates: GeoPoint(37.7755, -122.4185),
          status: LocationAccessStatus.granted,
          isFallback: false,
        ),
      );
      await controller.retryLocationPermission();
      expect(controller.isFallbackLocation, isFalse);
      expect(controller.locationNotice, isNull);

      // Radius filter (1 km vs 5 km)
      await controller.setRadius(SearchRadius.oneKm);
      expect(
        controller.allCafes.every((c) => c.distanceMeters <= 1000),
        isTrue,
      );
      await controller.setRadius(SearchRadius.fiveKm);

      // Min rating + work-friendly filter
      controller.setMinRating(MinimumRating.fourFivePlus);
      controller.toggleWorkFriendly();
      expect(
        controller.filteredCafes
            .every((c) => c.rating >= 4.5 && c.isWorkFriendly),
        isTrue,
      );

      // Select café & toggle travel mode
      final target = controller.filteredCafes.first;
      await controller.selectCafeAndLoadRoute(target);
      expect(controller.activeRoute?.travelMode, TravelMode.walking);
      final walkSeconds = controller.activeRoute!.durationSeconds;

      await controller.setTravelMode(TravelMode.driving);
      expect(controller.activeRoute?.travelMode, TravelMode.driving);
      expect(controller.activeRoute!.durationSeconds, lessThan(walkSeconds));

      await controller.setTravelMode(TravelMode.transit);
      expect(controller.activeRoute?.travelMode, TravelMode.transit);

      controller.dispose();
      locationService.dispose();
    });

    test(
        'subscribes with 25m filter, updates live distances without refetching '
        'small moves, refetches beyond 350m, recenters, and cancels on dispose',
        () async {
      final locationService = FakeLocationService(
        initialResolution: const LocationResolution(
          coordinates: GeoPoint(37.7749, -122.4194),
          status: LocationAccessStatus.granted,
          isFallback: false,
        ),
      );
      final storage = InMemoryCafeLocalStorage();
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
      expect(locationService.lastRequestedDistanceFilterMeters, 25);
      expect(locationService.hasActiveListeners, isTrue);

      final initialCafe = controller.allCafes.first;
      final initialDistance = initialCafe.distanceMeters;
      final initialFetchCenter = controller.searchCenter;

      // Move 50m (< 350m threshold): updates live userLocation & cafe distances
      // without triggering a new remote searchCenter refetch.
      const smallMove = GeoPoint(37.77535, -122.4194);
      locationService.emitLocation(smallMove);
      await Future<void>.delayed(Duration.zero);

      expect(controller.userLocation, smallMove);
      expect(controller.searchCenter, initialFetchCenter);
      final updatedCafe =
          controller.allCafes.firstWhere((c) => c.id == initialCafe.id);
      expect(
        updatedCafe.distanceMeters,
        isNot(equals(initialDistance)),
      );

      // Move > 400m (>= 350m threshold): triggers nearby search around new coords.
      const largeMove = GeoPoint(37.7790, -122.4194);
      locationService.emitLocation(largeMove);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(controller.userLocation, largeMove);
      expect(controller.searchCenter, largeMove);

      // Recenter resets searchCenter back to live userLocation and increments camera nonce.
      final nonceBefore = controller.cameraFocusNonce;
      await controller.recenterToUser();
      expect(controller.cameraFocusNonce, greaterThan(nonceBefore));
      expect(controller.searchCenter, controller.userLocation);

      // Disposing cancels the live stream subscription.
      controller.dispose();
      await Future<void>.delayed(Duration.zero);
      expect(locationService.hasActiveListeners, isFalse);

      locationService.dispose();
    });

    test('opens app or location settings for deniedForever and serviceDisabled',
        () async {
      final locationService = FakeLocationService(
        initialResolution: const LocationResolution(
          coordinates: LocationService.defaultFallbackLocation,
          status: LocationAccessStatus.serviceDisabled,
          isFallback: true,
          statusMessage: 'Location services are turned off.',
        ),
      );
      final storage = InMemoryCafeLocalStorage();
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
      await controller.openPermissionSettings();
      expect(locationService.openedLocationSettings, isTrue);

      locationService.setResolution(
        const LocationResolution(
          coordinates: LocationService.defaultFallbackLocation,
          status: LocationAccessStatus.deniedForever,
          isFallback: true,
          statusMessage: 'Location permission permanently denied.',
        ),
      );
      await controller.retryLocationPermission();
      await controller.openPermissionSettings();
      expect(locationService.openedAppSettings, isTrue);

      controller.dispose();
      locationService.dispose();
    });

    test(
        'GoogleCafeRepository never falls back to mock data and passes live coords',
        () async {
      final storage = InMemoryCafeLocalStorage();
      final missingKeyRepo = GoogleCafeRepository(
        localStorage: storage,
        placesClient: GooglePlacesApiClient(apiKey: ''),
        routesClient: GoogleRoutesApiClient(apiKey: ''),
        apiKey: '',
      );

      await expectLater(
        missingKeyRepo.fetchNearbyCafes(
          center: const GeoPoint(18.5204, 73.8567),
          radiusMeters: 2000,
        ),
        throwsA(isA<PlacesApiException>()),
      );

      // With a valid key, controller triggers searchNearby using exact resolved coords.
      GeoPoint? sentCenter;
      final mockHttp = MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final center = ((body['locationRestriction'] as Map<String, dynamic>)['circle']
                as Map<String, dynamic>)['center'] as Map<String, dynamic>;
        sentCenter = GeoPoint(
          (center['latitude'] as num).toDouble(),
          (center['longitude'] as num).toDouble(),
        );
        return http.Response(
          jsonEncode({
            'places': [
              {
                'id': 'live-place-1',
                'displayName': {'text': 'Live City Roasters'},
                'shortFormattedAddress': 'FC Road',
                'location': {'latitude': 18.5210, 'longitude': 73.8570},
                'rating': 4.6,
                'userRatingCount': 180,
                'currentOpeningHours': {'openNow': true},
              },
            ],
          }),
          200,
        );
      });

      final liveRepo = GoogleCafeRepository(
        localStorage: storage,
        placesClient: GooglePlacesApiClient(
          apiKey: 'live-key',
          httpClient: mockHttp,
        ),
        routesClient: GoogleRoutesApiClient(apiKey: 'live-key'),
        apiKey: 'live-key',
      );
      final locationService = FakeLocationService(
        initialResolution: const LocationResolution(
          coordinates: GeoPoint(18.5204, 73.8567),
          status: LocationAccessStatus.granted,
          isFallback: false,
        ),
      );
      final controller = CafeDiscoveryController(
        repository: liveRepo,
        localStorage: storage,
        locationService: locationService,
      );

      await controller.initialize();
      expect(sentCenter, const GeoPoint(18.5204, 73.8567));
      expect(controller.allCafes.single.name, 'Live City Roasters');

      controller.dispose();
      locationService.dispose();
    });
  });
}
