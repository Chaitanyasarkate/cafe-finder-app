import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/location/geo_point.dart';
import '../../../../core/location/location_service.dart';
import '../../../../core/storage/cafe_local_storage.dart';
import '../../../ai/data/gemini_cafe_assistant.dart';
import '../../../ai/domain/entities/cafe_ai_summary.dart';
import '../../domain/entities/cafe.dart';
import '../../domain/entities/cafe_filter.dart';
import '../../domain/entities/cafe_route.dart';
import '../../domain/entities/cafe_user_record.dart';
import '../../domain/repositories/cafe_repository.dart';
import '../../data/google_places_api_client.dart';

/// Central state controller coordinating real-time GPS, Google Places (New),
/// Gemini review summaries & NLP filters, Meet in the Middle, Coffee Crawl,
/// route polylines, theme switching, and offline-ready local persistence.
class CafeDiscoveryController extends ChangeNotifier {
  CafeDiscoveryController({
    required this._repository,
    required this._localStorage,
    required this._locationService,
    CafeAiAssistant? aiAssistant,
    ThemeMode initialThemeMode = ThemeMode.light,
  })  : _aiAssistant = aiAssistant ?? GeminiCafeAssistant(apiKey: ''),
        _themeMode = initialThemeMode;

  static const int liveDistanceFilterMeters = 25;
  static const int liveRefetchThresholdMeters = 350;

  final CafeRepository _repository;
  final CafeLocalStorage _localStorage;
  final LocationService _locationService;
  final CafeAiAssistant _aiAssistant;

  StreamSubscription<GeoPoint>? _locationSub;
  GeoPoint? _lastApiFetchCenter;
  bool _disposed = false;

  List<Cafe> _cafes = const [];
  Map<String, CafeUserRecord> _userRecords = {};
  Map<String, CafeAiSummary> _aiSummaries = {};
  final Set<String> _loadingSummaryIds = {};

  CafeFilterState _filter = const CafeFilterState();
  String? _selectedCafeId;
  String? _aiFilterNotice;

  GeoPoint _userLocation = LocationService.defaultFallbackLocation;
  GeoPoint _searchCenter = LocationService.defaultFallbackLocation;
  LocationAccessStatus _locationStatus = LocationAccessStatus.granted;
  bool _isFallbackLocation = true;
  String? _locationNotice;
  String? _apiNotice;

  // Meet in the Middle state
  GeoPoint? _midpointLocation;
  GeoPoint? _midpointPointA;
  GeoPoint? _midpointPointB;
  String? _midpointLabel;

  // Multi-stop Coffee Crawl state
  final List<Cafe> _crawlStops = [];

  TravelMode _travelMode = TravelMode.walking;
  CafeRoute? _activeRoute;
  bool _isLoadingRoute = false;

  bool _isLoading = true;
  String? _errorMessage;
  ThemeMode _themeMode;
  int _cameraFocusNonce = 0;

  // Getters
  List<Cafe> get allCafes => _cafes;
  CafeFilterState get filter => _filter;
  String? get selectedCafeId => _selectedCafeId;
  String? get aiFilterNotice => _aiFilterNotice;
  GeoPoint get userLocation => _userLocation;
  GeoPoint get searchCenter => _searchCenter;
  LocationAccessStatus get locationStatus => _locationStatus;
  bool get isFallbackLocation => _isFallbackLocation;
  String? get locationNotice => _locationNotice;
  String? get apiNotice => _apiNotice;

  GeoPoint? get midpointLocation => _midpointLocation;
  GeoPoint? get midpointPointA => _midpointPointA;
  GeoPoint? get midpointPointB => _midpointPointB;
  String? get midpointLabel => _midpointLabel;
  bool get isMeetInMiddleActive => _midpointLocation != null;

  List<Cafe> get crawlStops => List.unmodifiable(_crawlStops);
  bool isInCrawl(String cafeId) => _crawlStops.any((c) => c.id == cafeId);

  TravelMode get travelMode => _travelMode;
  CafeRoute? get activeRoute => _activeRoute;
  bool get isLoadingRoute => _isLoadingRoute;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  int get cameraFocusNonce => _cameraFocusNonce;

  int get bookmarkedCount =>
      _userRecords.values.where((r) => r.isBookmarked).length;

  int get visitedCount => _userRecords.values.where((r) => r.isVisited).length;

  int get notedCount =>
      _userRecords.values.where((r) => r.hasTastingNote).length;

  CafeUserRecord recordFor(String cafeId) {
    return _userRecords[cafeId] ?? CafeUserRecord(cafeId: cafeId);
  }

  bool isBookmarked(String cafeId) => recordFor(cafeId).isBookmarked;

  bool isVisited(String cafeId) => recordFor(cafeId).isVisited;

  String tastingNoteFor(String cafeId) => recordFor(cafeId).tastingNote;

  CafeAiSummary? aiSummaryFor(String cafeId) => _aiSummaries[cafeId];

  bool isLoadingAiSummary(String cafeId) => _loadingSummaryIds.contains(cafeId);

  List<Cafe> get filteredCafes {
    final query = _filter.query.trim().toLowerCase();
    return _cafes.where((cafe) {
      final record = recordFor(cafe.id);

      if (_filter.openNowOnly && !cafe.isOpen) return false;
      if (_filter.bookmarkedOnly && !record.isBookmarked) return false;
      if (_filter.visitedOnly && !record.isVisited) return false;
      if (_filter.minRating.value > 0 && cafe.rating < _filter.minRating.value) {
        return false;
      }
      if (_filter.workFriendlyOnly && !cafe.isWorkFriendly) return false;

      if (query.isEmpty) return true;

      return cafe.name.toLowerCase().contains(query) ||
          cafe.neighborhood.toLowerCase().contains(query) ||
          cafe.address.toLowerCase().contains(query) ||
          cafe.signatureDrink.toLowerCase().contains(query) ||
          cafe.roastProfile.toLowerCase().contains(query) ||
          record.tastingNote.toLowerCase().contains(query) ||
          cafe.reviews.any((r) => r.text.toLowerCase().contains(query));
    }).toList(growable: false);
  }

  /// Offline-ready entries combining live cafés and persisted [SavedCafeSnapshot]s
  /// for "My Saved & Coffee Log".
  List<({Cafe cafe, CafeUserRecord record})> get offlineCoffeeLogEntries {
    final entries = <({Cafe cafe, CafeUserRecord record})>[];
    final liveById = {for (final cafe in _cafes) cafe.id: cafe};

    for (final record in _userRecords.values) {
      if (record.isDefault) continue;
      final liveCafe = liveById[record.cafeId];
      final resolvedCafe = liveCafe ?? record.snapshot?.toCafe(record.cafeId);
      if (resolvedCafe != null) {
        entries.add((cafe: resolvedCafe, record: record));
      }
    }

    entries.sort((a, b) {
      final aTime = a.record.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bTime = b.record.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bTime.compareTo(aTime);
    });
    return entries;
  }

  Cafe? get selectedCafe {
    if (_selectedCafeId == null) return null;
    for (final cafe in _cafes) {
      if (cafe.id == _selectedCafeId) return cafe;
    }
    for (final entry in offlineCoffeeLogEntries) {
      if (entry.cafe.id == _selectedCafeId) return entry.cafe;
    }
    return null;
  }

  Future<void> initialize() async {
    await loadPersistedRecords();
    await resolveLocationAndFetch();
  }

  Future<void> loadPersistedRecords() async {
    final results = await Future.wait([
      _localStorage.loadUserRecords(),
      _localStorage.loadAiSummaries(),
    ]);
    _userRecords = Map<String, CafeUserRecord>.from(
      results[0] as Map<String, CafeUserRecord>,
    );
    _aiSummaries = Map<String, CafeAiSummary>.from(
      results[1] as Map<String, CafeAiSummary>,
    );
    notifyListeners();
  }

  Future<void> resolveLocationAndFetch() async {
    _isLoading = true;
    _safeNotifyListeners();

    final resolution = await _locationService.resolveCurrentLocation();
    if (_disposed) return;

    _userLocation = resolution.coordinates;
    if (!isMeetInMiddleActive) {
      _searchCenter = resolution.coordinates;
    }
    _locationStatus = resolution.status;
    _isFallbackLocation = resolution.isFallback;
    _locationNotice = resolution.statusMessage;
    _cameraFocusNonce++;

    if (resolution.status == LocationAccessStatus.granted) {
      _startLocationStream();
    } else {
      await _locationSub?.cancel();
      _locationSub = null;
    }

    debugPrint(
      '[CafeDiscoveryController] Resolved coords '
      '(fallback=${resolution.isFallback}, status=${resolution.status.name}) -> '
      'fetchNearbyCafes(lat=${_searchCenter.latitude}, lng=${_searchCenter.longitude})',
    );
    await loadNearbyCafes(focusCamera: true);
  }

  void _startLocationStream() {
    _locationSub?.cancel();
    _locationSub = _locationService
        .watchLocation(distanceFilterMeters: liveDistanceFilterMeters)
        .listen(_onLiveLocationUpdated);
  }

  void _onLiveLocationUpdated(GeoPoint newPoint) {
    if (_disposed) return;
    final wasFallback = _isFallbackLocation;
    _userLocation = newPoint;
    _isFallbackLocation = false;
    _locationStatus = LocationAccessStatus.granted;
    _locationNotice = null;

    _cafes = _cafes.map((cafe) {
      final updatedDistance =
          newPoint.distanceMetersTo(cafe.coordinates).round();
      return cafe.copyWith(distanceMeters: updatedDistance);
    }).toList()
      ..sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));

    final lastFetch = _lastApiFetchCenter;
    final movedBeyondThreshold = lastFetch == null ||
        lastFetch.distanceMetersTo(newPoint) >= liveRefetchThresholdMeters;
    if (!isMeetInMiddleActive &&
        !_isLoading &&
        _filter.query.trim().isEmpty &&
        (wasFallback || _cafes.isEmpty || movedBeyondThreshold)) {
      _searchCenter = newPoint;
      debugPrint(
        '[CafeDiscoveryController] Live update -> '
        'fetchNearbyCafes(lat=${newPoint.latitude}, lng=${newPoint.longitude})',
      );
      loadNearbyCafes(focusCamera: wasFallback);
    } else {
      _safeNotifyListeners();
    }
  }

  Future<void> retryLocationPermission() async {
    await resolveLocationAndFetch();
  }

  Future<void> openPermissionSettings() async {
    if (_locationStatus == LocationAccessStatus.serviceDisabled) {
      await _locationService.openLocationSettings();
    } else {
      await _locationService.openAppSettings();
    }
  }

  Future<void> recenterToUser() async {
    if (_locationStatus != LocationAccessStatus.granted || _isFallbackLocation) {
      await resolveLocationAndFetch();
      return;
    }
    final movedRemote = _searchCenter.distanceMetersTo(_userLocation) > 250;
    _midpointLocation = null;
    _midpointPointA = null;
    _midpointPointB = null;
    _midpointLabel = null;
    _searchCenter = _userLocation;
    _cameraFocusNonce++;
    _safeNotifyListeners();

    if (movedRemote) {
      _filter = _filter.copyWith(query: '');
      _aiFilterNotice = null;
      await loadNearbyCafes(focusCamera: true);
    }
  }

  Future<void> loadNearbyCafes({
    String? remoteQuery,
    bool focusCamera = false,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _safeNotifyListeners();

    try {
      final result = await _repository.fetchNearbyCafes(
        center: _searchCenter,
        radiusMeters: _filter.radius.meters,
        searchQuery: remoteQuery,
        openNowOnly: _filter.openNowOnly,
      );
      if (_disposed) return;

      _cafes = result.cafes.map((cafe) {
        final distanceFromUser =
            _userLocation.distanceMetersTo(cafe.coordinates).round();
        return cafe.copyWith(distanceMeters: distanceFromUser);
      }).toList()
        ..sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));

      _searchCenter = result.resolvedCenter;
      _lastApiFetchCenter = result.resolvedCenter;
      _apiNotice = result.notice;
      if (focusCamera) {
        _cameraFocusNonce++;
      }

      if (_cafes.isNotEmpty &&
          (_selectedCafeId == null ||
              !_cafes.any((c) => c.id == _selectedCafeId))) {
        _selectedCafeId = _cafes.first.id;
      }

      debugPrint(
        '[CafeDiscoveryController] Loaded ${_cafes.length} cafes around '
        'lat=${_searchCenter.latitude}, lng=${_searchCenter.longitude}',
      );
    } on PlacesApiException catch (error) {
      _cafes = const [];
      _errorMessage = error.message;
    } catch (error) {
      _cafes = const [];
      _errorMessage = 'Could not load nearby cafés. Please try again.';
    } finally {
      _isLoading = false;
      _safeNotifyListeners();
    }
  }

  void updateSearchQuery(String query) {
    if (_filter.query == query) return;
    _filter = _filter.copyWith(query: query);
    if (query.trim().isEmpty) {
      _aiFilterNotice = null;
    }
    notifyListeners();
  }

  /// Parses natural-language search input via Gemini (with local fallback),
  /// applies structured filter chips, and runs Places search if needed.
  Future<void> submitSmartSearch(String rawInput) async {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) {
      _aiFilterNotice = null;
      _filter = _filter.copyWith(query: '');
      _searchCenter = _midpointLocation ?? _userLocation;
      await loadNearbyCafes();
      return;
    }

    final parsed = await _aiAssistant.parseNaturalLanguageSearch(trimmed);
    final previousRadius = _filter.radius;

    _filter = _filter.copyWith(
      query: parsed.searchQuery,
      radius: parsed.radius ?? _filter.radius,
      minRating: parsed.minRating ?? _filter.minRating,
      openNowOnly: parsed.openNowOnly ?? _filter.openNowOnly,
      workFriendlyOnly: parsed.workFriendlyOnly ?? _filter.workFriendlyOnly,
    );
    _aiFilterNotice = parsed.summaryLabel;
    notifyListeners();

    if (parsed.searchQuery.isNotEmpty || _filter.radius != previousRadius) {
      await loadNearbyCafes(
        remoteQuery: parsed.searchQuery.isEmpty ? null : parsed.searchQuery,
        focusCamera: true,
      );
    }
  }

  Future<void> setRadius(SearchRadius radius) async {
    if (_filter.radius == radius) return;
    _filter = _filter.copyWith(radius: radius);
    _safeNotifyListeners();
    await loadNearbyCafes(
      remoteQuery: _filter.query.trim().isEmpty ? null : _filter.query,
      focusCamera: true,
    );
  }

  void setMinRating(MinimumRating rating) {
    if (_filter.minRating == rating) return;
    _filter = _filter.copyWith(minRating: rating);
    notifyListeners();
  }

  void toggleOpenNow() {
    _filter = _filter.copyWith(openNowOnly: !_filter.openNowOnly);
    notifyListeners();
  }

  void toggleWorkFriendly() {
    _filter = _filter.copyWith(workFriendlyOnly: !_filter.workFriendlyOnly);
    notifyListeners();
  }

  void toggleBookmarkedOnly() {
    _filter = _filter.copyWith(bookmarkedOnly: !_filter.bookmarkedOnly);
    notifyListeners();
  }

  void toggleVisitedOnly() {
    _filter = _filter.copyWith(visitedOnly: !_filter.visitedOnly);
    notifyListeners();
  }

  Future<void> clearFilters() async {
    final hadRemoteQuery = _filter.query.trim().isNotEmpty;
    final hadNonDefaultRadius = _filter.radius != SearchRadius.twoKm;
    _filter = const CafeFilterState();
    _aiFilterNotice = null;
    notifyListeners();

    if (hadRemoteQuery || hadNonDefaultRadius) {
      _searchCenter = _midpointLocation ?? _userLocation;
      await loadNearbyCafes();
    }
  }

  /// Resolves two addresses/locations, computes their geographic midpoint,
  /// and loads cafés near the midpoint.
  Future<bool> applyMeetInMiddle({
    required String locationA,
    required String locationB,
  }) async {
    final resolvedA = locationA.trim().isEmpty ||
            locationA.trim().toLowerCase() == 'my location'
        ? ResolvedPlacePoint(label: 'My Location', coordinates: _userLocation)
        : await _repository.resolveLocationQuery(
            locationA,
            biasCenter: _userLocation,
          );

    final resolvedB = await _repository.resolveLocationQuery(
      locationB,
      biasCenter: _userLocation,
    );

    if (resolvedA == null || resolvedB == null) {
      return false;
    }

    final midpoint = GeoPoint(
      (resolvedA.coordinates.latitude + resolvedB.coordinates.latitude) / 2,
      (resolvedA.coordinates.longitude + resolvedB.coordinates.longitude) / 2,
    );

    _midpointPointA = resolvedA.coordinates;
    _midpointPointB = resolvedB.coordinates;
    _midpointLocation = midpoint;
    _midpointLabel = '${resolvedA.label} ↔ ${resolvedB.label}';
    _searchCenter = midpoint;
    _cameraFocusNonce++;
    notifyListeners();

    await loadNearbyCafes(focusCamera: true);
    return true;
  }

  Future<void> clearMeetInMiddle() async {
    if (!isMeetInMiddleActive) return;
    _midpointLocation = null;
    _midpointPointA = null;
    _midpointPointB = null;
    _midpointLabel = null;
    _searchCenter = _userLocation;
    _cameraFocusNonce++;
    _safeNotifyListeners();
    await loadNearbyCafes(focusCamera: true);
  }

  // Multi-stop Coffee Crawl actions
  void toggleCrawlStop(Cafe cafe) {
    final existingIdx = _crawlStops.indexWhere((c) => c.id == cafe.id);
    if (existingIdx != -1) {
      _crawlStops.removeAt(existingIdx);
    } else {
      _crawlStops.add(cafe);
    }
    notifyListeners();
  }

  void removeCrawlStop(String cafeId) {
    _crawlStops.removeWhere((c) => c.id == cafeId);
    notifyListeners();
  }

  void reorderCrawlStop(int oldIndex, int newIndex) {
    final item = _crawlStops.removeAt(oldIndex);
    _crawlStops.insert(newIndex.clamp(0, _crawlStops.length), item);
    notifyListeners();
  }

  void clearCrawl() {
    _crawlStops.clear();
    if (_activeRoute?.cafeId.startsWith('crawl_') == true) {
      _activeRoute = null;
    }
    notifyListeners();
  }

  Future<CafeRoute?> computeCrawlRoute() async {
    if (_crawlStops.isEmpty) return null;
    _isLoadingRoute = true;
    notifyListeners();

    try {
      final route = await _repository.fetchMultiStopRoute(
        origin: _userLocation,
        stops: _crawlStops,
        travelMode: _travelMode,
      );
      _activeRoute = route;
      return route;
    } finally {
      _isLoadingRoute = false;
      notifyListeners();
    }
  }

  /// Loads cached AI summary or generates and caches a new summary via Gemini.
  Future<CafeAiSummary> loadOrGenerateAiSummary(Cafe cafe) async {
    final cached = _aiSummaries[cafe.id];
    if (cached != null) return cached;

    _loadingSummaryIds.add(cafe.id);
    notifyListeners();

    try {
      final summary = await _aiAssistant.summarizeReviews(cafe);
      _aiSummaries[cafe.id] = summary;
      await _localStorage.saveAiSummary(summary);
      return summary;
    } finally {
      _loadingSummaryIds.remove(cafe.id);
      notifyListeners();
    }
  }

  void selectCafe(String? cafeId) {
    if (_selectedCafeId == cafeId) return;
    _selectedCafeId = cafeId;
    notifyListeners();
  }

  Future<void> selectCafeAndLoadRoute(Cafe cafe) async {
    _selectedCafeId = cafe.id;
    _isLoadingRoute = true;
    notifyListeners();

    try {
      final route = await _repository.fetchRoute(
        origin: _userLocation,
        destination: cafe,
        travelMode: _travelMode,
      );
      if (_selectedCafeId == cafe.id) {
        _activeRoute = route;
      }
    } finally {
      _isLoadingRoute = false;
      notifyListeners();
    }
  }

  Future<void> setTravelMode(TravelMode mode) async {
    if (_travelMode == mode && _activeRoute != null) return;
    _travelMode = mode;

    if (_activeRoute?.cafeId.startsWith('crawl_') == true &&
        _crawlStops.isNotEmpty) {
      await computeCrawlRoute();
      return;
    }

    final cafe = selectedCafe;
    if (cafe == null) {
      notifyListeners();
      return;
    }
    await selectCafeAndLoadRoute(cafe);
  }

  void clearActiveRoute() {
    if (_activeRoute == null) return;
    _activeRoute = null;
    notifyListeners();
  }

  Future<void> toggleBookmark(String cafeId, {Cafe? cafe}) async {
    final current = recordFor(cafeId);
    final snapshot = _resolveSnapshot(cafeId, cafe, current);
    final updated = current.copyWith(
      isBookmarked: !current.isBookmarked,
      updatedAt: DateTime.now(),
      snapshot: snapshot,
    );
    await _persistRecord(updated);
  }

  Future<void> toggleVisited(String cafeId, {Cafe? cafe}) async {
    final current = recordFor(cafeId);
    final snapshot = _resolveSnapshot(cafeId, cafe, current);
    final updated = current.copyWith(
      isVisited: !current.isVisited,
      updatedAt: DateTime.now(),
      snapshot: snapshot,
    );
    await _persistRecord(updated);
  }

  Future<void> saveTastingNote(
    String cafeId,
    String note, {
    Cafe? cafe,
  }) async {
    final current = recordFor(cafeId);
    final snapshot = _resolveSnapshot(cafeId, cafe, current);
    final updated = current.copyWith(
      tastingNote: note.trim(),
      updatedAt: DateTime.now(),
      snapshot: snapshot,
    );
    await _persistRecord(updated);
  }

  SavedCafeSnapshot? _resolveSnapshot(
    String cafeId,
    Cafe? explicitCafe,
    CafeUserRecord current,
  ) {
    if (explicitCafe != null) {
      return SavedCafeSnapshot.fromCafe(explicitCafe);
    }
    for (final c in _cafes) {
      if (c.id == cafeId) return SavedCafeSnapshot.fromCafe(c);
    }
    return current.snapshot;
  }

  Future<void> _persistRecord(CafeUserRecord record) async {
    if (record.isDefault) {
      _userRecords.remove(record.cafeId);
    } else {
      _userRecords[record.cafeId] = record;
    }
    notifyListeners();
    await _repository.saveUserRecord(record);
  }

  Future<void> toggleThemeMode() async {
    final next = _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    _themeMode = next;
    notifyListeners();
    await _localStorage.saveThemeMode(next);
  }

  void _safeNotifyListeners() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _locationSub?.cancel();
    _locationSub = null;
    super.dispose();
  }
}
