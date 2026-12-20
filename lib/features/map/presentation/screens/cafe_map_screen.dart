import 'package:material_ui/material_ui.dart';

import '../../../../core/location/location_service.dart';
import '../../../cafes/domain/entities/cafe.dart';
import '../../../cafes/domain/entities/cafe_route.dart';
import '../../../cafes/presentation/controllers/cafe_discovery_controller.dart';
import '../../../cafes/presentation/screens/saved_coffee_log_screen.dart';
import '../../../cafes/presentation/widgets/cafe_detail_sheet.dart';
import '../../../cafes/presentation/widgets/coffee_crawl_sheet.dart';
import '../../../cafes/presentation/widgets/meet_in_middle_sheet.dart';
import '../widgets/cafe_google_map.dart';
import '../widgets/floating_search_filter_bar.dart';
import '../widgets/nearby_cafes_sheet.dart';

/// Primary full-screen Google Maps discovery shell with live GPS,
/// Gemini NLP search & summaries, Meet in the Middle, Coffee Crawl,
/// My Saved & Coffee Log navigation, and [DraggableScrollableSheet].
class CafeMapScreen extends StatefulWidget {
  const CafeMapScreen({
    super.key,
    required this.controller,
    this.mapBuilder,
  });

  final CafeDiscoveryController controller;
  final Widget Function(BuildContext context)? mapBuilder;

  @override
  State<CafeMapScreen> createState() => _CafeMapScreenState();
}

class _CafeMapScreenState extends State<CafeMapScreen> {
  final CafeMapController _mapController = CafeMapController();
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();
  final ValueNotifier<double> _sheetExtentNotifier = ValueNotifier<double>(
    NearbyCafesSheet.initialExtent,
  );

  late final AppLifecycleListener _lifecycleListener;
  bool _bannerDismissed = false;
  bool _awaitingSettingsReturn = false;

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(
      onResume: () {
        if (_awaitingSettingsReturn) {
          _awaitingSettingsReturn = false;
          if (mounted) {
            setState(() => _bannerDismissed = false);
          }
          widget.controller.retryLocationPermission();
        }
      },
    );
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    _sheetController.dispose();
    _sheetExtentNotifier.dispose();
    super.dispose();
  }

  Future<void> _openCafeDetail(Cafe cafe) async {
    widget.controller.selectCafeAndLoadRoute(cafe);
    _mapController.animateTo(cafe.coordinates, zoom: 15.2);
    await CafeDetailSheet.show(
      context,
      cafe: cafe,
      controller: widget.controller,
    );
  }

  Future<void> _handleMarkerTapped(Cafe cafe) async {
    await _openCafeDetail(cafe);
  }

  void _openSavedCoffeeLog() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SavedCoffeeLogScreen(controller: widget.controller),
      ),
    );
  }

  void _openMeetInMiddle() {
    MeetInMiddleSheet.show(
      context,
      controller: widget.controller,
    );
  }

  void _openCoffeeCrawl() {
    CoffeeCrawlSheet.show(
      context,
      controller: widget.controller,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final screenHeight = constraints.maxHeight;

          return ListenableBuilder(
            listenable: widget.controller,
            builder: (context, _) {
              final cafes = widget.controller.filteredCafes;
              final bookmarkedIds = {
                for (final cafe in widget.controller.allCafes)
                  if (widget.controller.isBookmarked(cafe.id)) cafe.id,
              };
              final activeRoute = widget.controller.activeRoute;
              final showPermissionBanner = !_bannerDismissed &&
                  widget.controller.isFallbackLocation &&
                  widget.controller.locationNotice != null;

              return Stack(
                children: [
                  // 1. Full-screen Google Maps view with explicit bounded dimensions (important on Web)
                  Positioned.fill(
                    child: SizedBox(
                      width: constraints.maxWidth,
                      height: screenHeight,
                      child: widget.mapBuilder?.call(context) ??
                          CafeGoogleMap(
                            cafes: cafes,
                            userLocation: widget.controller.userLocation,
                            searchCenter: widget.controller.searchCenter,
                            searchRadiusMeters:
                                widget.controller.filter.radius.meters,
                            selectedCafeId: widget.controller.selectedCafeId,
                            bookmarkedIds: bookmarkedIds,
                            activeRoute: activeRoute,
                            isDarkMode: widget.controller.isDarkMode,
                            isFallbackLocation:
                                widget.controller.isFallbackLocation,
                            cameraFocusNonce:
                                widget.controller.cameraFocusNonce,
                            midpointLocation:
                                widget.controller.midpointLocation,
                            mapController: _mapController,
                            onCafeMarkerTapped: _handleMarkerTapped,
                          ),
                    ),
                  ),

                  // 2. Floating top search/filter bar + active context notices
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FloatingSearchFilterBar(
                          filterState: widget.controller.filter,
                          isDarkMode: widget.controller.isDarkMode,
                          savedCount: widget.controller.bookmarkedCount,
                          crawlStopCount: widget.controller.crawlStops.length,
                          isMeetInMiddleActive:
                              widget.controller.isMeetInMiddleActive,
                          onQueryChanged: widget.controller.updateSearchQuery,
                          onSearchSubmitted:
                              widget.controller.submitSmartSearch,
                          onRadiusSelected: widget.controller.setRadius,
                          onMinRatingSelected: widget.controller.setMinRating,
                          onToggleOpenNow: widget.controller.toggleOpenNow,
                          onToggleWorkFriendly:
                              widget.controller.toggleWorkFriendly,
                          onToggleBookmarkedOnly:
                              widget.controller.toggleBookmarkedOnly,
                          onOpenMeetInMiddle: _openMeetInMiddle,
                          onOpenCoffeeCrawl: _openCoffeeCrawl,
                          onThemeToggle: widget.controller.toggleThemeMode,
                          onOpenSavedLog: _openSavedCoffeeLog,
                        ),
                        if (widget.controller.aiFilterNotice != null)
                          _ContextPillBanner(
                            icon: Icons.auto_awesome_rounded,
                            label: widget.controller.aiFilterNotice!,
                            onClear: widget.controller.clearFilters,
                          ),
                        if (widget.controller.isMeetInMiddleActive &&
                            widget.controller.midpointLabel != null)
                          _ContextPillBanner(
                            icon: Icons.compare_arrows_rounded,
                            label:
                                'Midpoint: ${widget.controller.midpointLabel}',
                            onClear: widget.controller.clearMeetInMiddle,
                          ),
                        if (showPermissionBanner)
                          _LocationPermissionBanner(
                            message: widget.controller.locationNotice!,
                            status: widget.controller.locationStatus,
                            onRetry: () {
                              setState(() => _bannerDismissed = false);
                              widget.controller.retryLocationPermission();
                            },
                            onOpenSettings: () {
                              _awaitingSettingsReturn = true;
                              widget.controller.openPermissionSettings();
                            },
                            onDismiss: () =>
                                setState(() => _bannerDismissed = true),
                          ),
                      ],
                    ),
                  ),

                  // 3. Active route ETA pill + Recenter floating button
                  ValueListenableBuilder<double>(
                    valueListenable: _sheetExtentNotifier,
                    builder: (context, extent, _) {
                      final sheetTopOffset = extent * screenHeight;
                      final fabOpacity =
                          ((0.70 - extent) / 0.14).clamp(0.0, 1.0);

                      return Positioned(
                        left: 16,
                        right: 16,
                        bottom: sheetTopOffset + 14,
                        child: IgnorePointer(
                          ignoring: fabOpacity < 0.05,
                          child: AnimatedOpacity(
                            opacity: fabOpacity,
                            duration: const Duration(milliseconds: 120),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                if (activeRoute != null) ...[
                                  Flexible(
                                    child: _ActiveRoutePill(
                                      route: activeRoute,
                                      onClear:
                                          widget.controller.clearActiveRoute,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                ],
                                _RecenterButton(
                                  onPressed: () async {
                                    if (_bannerDismissed) {
                                      setState(() => _bannerDismissed = false);
                                    }
                                    await widget.controller.recenterToUser();
                                    _mapController.animateTo(
                                      widget.controller.userLocation,
                                    );
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context)
                                      ..hideCurrentSnackBar()
                                      ..showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            widget.controller.isFallbackLocation
                                                ? 'Centered on fallback area'
                                                : 'Centered on your live GPS location',
                                          ),
                                          duration:
                                              const Duration(milliseconds: 1400),
                                        ),
                                      );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                  // 4. Smooth DraggableScrollableSheet of nearby cafés
                  NotificationListener<DraggableScrollableNotification>(
                    onNotification: (notification) {
                      _sheetExtentNotifier.value = notification.extent;
                      return false;
                    },
                    child: NearbyCafesSheet(
                      sheetController: _sheetController,
                      cafes: cafes,
                      selectedCafeId: widget.controller.selectedCafeId,
                      isLoading: widget.controller.isLoading,
                      hasActiveFilters:
                          widget.controller.filter.hasActiveFilters,
                      errorMessage: widget.controller.errorMessage,
                      recordLookup: widget.controller.recordFor,
                      onCafeTapped: _openCafeDetail,
                      onBookmarkToggle: widget.controller.toggleBookmark,
                      onRefresh: widget.controller.loadNearbyCafes,
                      onClearFilters: widget.controller.clearFilters,
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _ContextPillBanner extends StatelessWidget {
  const _ContextPillBanner({
    required this.icon,
    required this.label,
    required this.onClear,
  });

  final IconData icon;
  final String label;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      child: Material(
        color: colorScheme.tertiaryContainer.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(14),
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
          child: Row(
            children: [
              Icon(icon, size: 16, color: colorScheme.onTertiaryContainer),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onTertiaryContainer,
                  ),
                ),
              ),
              InkWell(
                onTap: onClear,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: colorScheme.onTertiaryContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LocationPermissionBanner extends StatelessWidget {
  const _LocationPermissionBanner({
    required this.message,
    required this.status,
    required this.onRetry,
    required this.onOpenSettings,
    required this.onDismiss,
  });

  final String message;
  final LocationAccessStatus status;
  final VoidCallback onRetry;
  final VoidCallback onOpenSettings;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final needsSettings = status == LocationAccessStatus.deniedForever ||
        status == LocationAccessStatus.serviceDisabled;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Material(
        color: colorScheme.surfaceContainerLowest.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(18),
        elevation: 3,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: colorScheme.outlineVariant),
          ),
          child: Row(
            children: [
              Icon(
                Icons.location_off_rounded,
                size: 20,
                color: colorScheme.secondary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              if (needsSettings)
                TextButton(
                  onPressed: onOpenSettings,
                  child: const Text('Settings'),
                ),
              TextButton(
                onPressed: onRetry,
                child: const Text('Retry'),
              ),
              IconButton(
                tooltip: 'Dismiss',
                onPressed: onDismiss,
                icon: const Icon(Icons.close_rounded, size: 18),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActiveRoutePill extends StatelessWidget {
  const _ActiveRoutePill({
    required this.route,
    required this.onClear,
  });

  final CafeRoute route;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isCrawl = route.cafeId.startsWith('crawl_');
    final icon = isCrawl
        ? Icons.route_rounded
        : switch (route.travelMode) {
            TravelMode.walking => Icons.directions_walk_rounded,
            TravelMode.driving => Icons.directions_car_rounded,
            TravelMode.transit => Icons.directions_transit_rounded,
          };

    return Material(
      color: colorScheme.tertiary,
      borderRadius: BorderRadius.circular(18),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: colorScheme.onTertiary),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                '${isCrawl ? 'Crawl • ' : ''}${route.formattedDuration} • ${route.formattedDistance}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colorScheme.onTertiary,
                ),
              ),
            ),
            const SizedBox(width: 4),
            InkWell(
              onTap: onClear,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  Icons.close_rounded,
                  size: 16,
                  color: colorScheme.onTertiary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecenterButton extends StatelessWidget {
  const _RecenterButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return FloatingActionButton.extended(
      heroTag: 'recenter_map_fab',
      onPressed: onPressed,
      backgroundColor: colorScheme.surfaceContainerLowest,
      foregroundColor: colorScheme.primary,
      elevation: 4,
      icon: Icon(
        Icons.my_location_rounded,
        size: 20,
        color: colorScheme.tertiary,
      ),
      label: Text(
        'Recenter',
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: colorScheme.onSurface,
            ),
      ),
    );
  }
}
