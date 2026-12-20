import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/app_config.dart';
import '../core/location/location_service.dart';
import '../core/storage/cafe_local_storage.dart';
import '../core/storage/shared_prefs_cafe_local_storage.dart';
import '../features/ai/data/gemini_cafe_assistant.dart';
import '../features/cafes/data/google_cafe_repository.dart';
import '../features/cafes/data/google_places_api_client.dart';
import '../features/cafes/data/google_routes_api_client.dart';
import '../features/cafes/domain/repositories/cafe_repository.dart';
import '../features/cafes/presentation/controllers/cafe_discovery_controller.dart';

/// Composition root assembling live location services, Google Places/Routes
/// repositories, Gemini AI assistant, local storage, and controllers.
class AppDependencies {
  AppDependencies({
    required this.localStorage,
    required this.locationService,
    required this.cafeRepository,
    required this.discoveryController,
  });

  final CafeLocalStorage localStorage;
  final LocationService locationService;
  final CafeRepository cafeRepository;
  final CafeDiscoveryController discoveryController;

  static Future<AppDependencies> bootstrap() async {
    final prefs = await SharedPreferences.getInstance();
    final localStorage = SharedPrefsCafeLocalStorage(prefs);
    final initialThemeMode = await localStorage.loadThemeMode();
    final locationService = GeolocatorLocationService();

    final placesClient = GooglePlacesApiClient(
      apiKey: AppConfig.googleMapsApiKey,
    );
    final routesClient = GoogleRoutesApiClient(
      apiKey: AppConfig.googleMapsApiKey,
    );
    final cafeRepository = GoogleCafeRepository(
      localStorage: localStorage,
      placesClient: placesClient,
      routesClient: routesClient,
      apiKey: AppConfig.googleMapsApiKey,
    );
    final aiAssistant = GeminiCafeAssistant(
      apiKey: AppConfig.geminiApiKey,
    );

    final discoveryController = CafeDiscoveryController(
      repository: cafeRepository,
      localStorage: localStorage,
      locationService: locationService,
      aiAssistant: aiAssistant,
      initialThemeMode: initialThemeMode ?? ThemeMode.light,
    );

    await discoveryController.loadPersistedRecords();
    // Resolve GPS & fetch Places asynchronously so initial shimmer renders cleanly.
    discoveryController.resolveLocationAndFetch();

    return AppDependencies(
      localStorage: localStorage,
      locationService: locationService,
      cafeRepository: cafeRepository,
      discoveryController: discoveryController,
    );
  }
}
