import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/cafe_shimmer.dart';
import '../../../ai/domain/entities/cafe_ai_summary.dart';
import '../../domain/entities/cafe.dart';
import '../../domain/entities/cafe_review.dart';
import '../../domain/entities/cafe_route.dart';
import '../controllers/cafe_discovery_controller.dart';
import '../utils/cafe_share_helper.dart';

/// Rich café detail modal with swipeable photo carousel, Gemini "What People Love"
/// and "Heads Up" summary (cached locally), top reviews, travel mode toggle,
/// Coffee Crawl & Share actions, and persisted personal tasting notes.
class CafeDetailSheet extends StatefulWidget {
  const CafeDetailSheet({
    super.key,
    required this.cafe,
    required this.controller,
  });

  final Cafe cafe;
  final CafeDiscoveryController controller;

  static Future<void> show(
    BuildContext context, {
    required Cafe cafe,
    required CafeDiscoveryController controller,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CafeDetailSheet(
        cafe: cafe,
        controller: controller,
      ),
    );
  }

  @override
  State<CafeDetailSheet> createState() => _CafeDetailSheetState();
}

class _CafeDetailSheetState extends State<CafeDetailSheet> {
  late final TextEditingController _noteController;
  bool _hasUnsavedChanges = false;
  bool _justSavedNote = false;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController(
      text: widget.controller.tastingNoteFor(widget.cafe.id),
    );
    _noteController.addListener(_onNoteChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.controller.loadOrGenerateAiSummary(widget.cafe);
      }
    });
  }

  void _onNoteChanged() {
    final persisted = widget.controller.tastingNoteFor(widget.cafe.id);
    final dirty = _noteController.text.trim() != persisted.trim();
    if (dirty != _hasUnsavedChanges || _justSavedNote) {
      setState(() {
        _hasUnsavedChanges = dirty;
        if (dirty) _justSavedNote = false;
      });
    }
  }

  @override
  void dispose() {
    _noteController.removeListener(_onNoteChanged);
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _saveNote() async {
    FocusScope.of(context).unfocus();
    HapticFeedback.lightImpact();
    await widget.controller.saveTastingNote(
      widget.cafe.id,
      _noteController.text,
      cafe: widget.cafe,
    );
    if (!mounted) return;
    setState(() {
      _hasUnsavedChanges = false;
      _justSavedNote = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final cafeTokens = context.cafeTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: DraggableScrollableSheet(
        initialChildSize: 0.80,
        minChildSize: 0.48,
        maxChildSize: 0.94,
        expand: false,
        builder: (context, scrollController) {
          return Container(
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border(
                top: BorderSide(color: colorScheme.outlineVariant),
              ),
            ),
            child: ListenableBuilder(
              listenable: widget.controller,
              builder: (context, _) {
                final record = widget.controller.recordFor(widget.cafe.id);
                final route = widget.controller.activeRoute;
                final matchingRoute =
                    route?.cafeId == widget.cafe.id ? route : null;
                final aiSummary =
                    widget.controller.aiSummaryFor(widget.cafe.id);
                final isLoadingSummary =
                    widget.controller.isLoadingAiSummary(widget.cafe.id);
                final inCrawl = widget.controller.isInCrawl(widget.cafe.id);

                return SingleChildScrollView(
                  controller: scrollController,
                  padding: EdgeInsets.fromLTRB(
                    20,
                    12,
                    20,
                    28 + MediaQuery.paddingOf(context).bottom,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 42,
                          height: 4.5,
                          decoration: BoxDecoration(
                            color: colorScheme.outline,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      _CafePhotoCarousel(
                        cafe: widget.cafe,
                        cafeTokens: cafeTokens,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.cafe.name,
                                  style: theme.textTheme.headlineSmall,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${widget.cafe.address} • ${widget.cafe.formattedDistance}',
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                          IconButton.filledTonal(
                            tooltip: 'Share café link',
                            onPressed: () async {
                              final shareBody =
                                  CafeShareHelper.buildCafeShareText(
                                widget.cafe,
                                tastingNote: record.tastingNote,
                              );
                              await CafeShareHelper.shareText(
                                shareBody,
                                subject: widget.cafe.name,
                              );
                            },
                            icon: const Icon(Icons.share_rounded, size: 19),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      // Bookmark, Visited, and Coffee Crawl toggles
                      Row(
                        children: [
                          Expanded(
                            child: _ActionToggleButton(
                              icon: record.isBookmarked
                                  ? Icons.bookmark_rounded
                                  : Icons.bookmark_border_rounded,
                              label: record.isBookmarked ? 'Saved' : 'Save',
                              isActive: record.isBookmarked,
                              onTap: () {
                                HapticFeedback.lightImpact();
                                widget.controller.toggleBookmark(
                                  widget.cafe.id,
                                  cafe: widget.cafe,
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _ActionToggleButton(
                              icon: record.isVisited
                                  ? Icons.check_circle_rounded
                                  : Icons.check_circle_outline_rounded,
                              label: record.isVisited ? 'Visited' : 'Visited?',
                              isActive: record.isVisited,
                              onTap: () {
                                HapticFeedback.lightImpact();
                                widget.controller.toggleVisited(
                                  widget.cafe.id,
                                  cafe: widget.cafe,
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _ActionToggleButton(
                              icon: inCrawl
                                  ? Icons.route_rounded
                                  : Icons.add_road_rounded,
                              label: inCrawl ? 'In Crawl' : '+ Crawl',
                              isActive: inCrawl,
                              onTap: () {
                                HapticFeedback.lightImpact();
                                widget.controller.toggleCrawlStop(widget.cafe);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Gemini Review Digest (What People Love & Heads Up)
                      _AiReviewDigestCard(
                        summary: aiSummary,
                        isLoading: isLoadingSummary,
                      ),
                      const SizedBox(height: 14),
                      // Travel Mode Toggle + Route ETA
                      _RoutePlannerCard(
                        travelMode: widget.controller.travelMode,
                        route: matchingRoute,
                        isLoading: widget.controller.isLoadingRoute,
                        onTravelModeChanged: widget.controller.setTravelMode,
                        onViewRouteOnMap: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(height: 14),
                      // Highlights & amenities
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(18),
                          border:
                              Border.all(color: colorScheme.outlineVariant),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.local_cafe_rounded,
                                  size: 18,
                                  color: colorScheme.secondary,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Highlights',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: colorScheme.secondary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              widget.cafe.signatureDrink,
                              style: theme.textTheme.titleMedium,
                            ),
                            if (widget.cafe.roastProfile.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                widget.cafe.roastProfile,
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (widget.cafe.amenities.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: widget.cafe.amenities
                              .map(
                                (amenity) => Chip(
                                  label: Text(
                                    amenity.label,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                  backgroundColor: colorScheme.surfaceContainer,
                                  side: BorderSide(
                                    color: colorScheme.outlineVariant,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ),
                              )
                              .toList(growable: false),
                        ),
                      ],
                      // Top Reviews
                      if (widget.cafe.reviews.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Text(
                              'Top Reviews',
                              style: theme.textTheme.titleSmall,
                            ),
                            const Spacer(),
                            if (widget.cafe.matchedWorkKeywords.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.tertiaryContainer,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.laptop_mac_rounded,
                                      size: 13,
                                      color: colorScheme.onTertiaryContainer,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      widget.cafe.matchedWorkKeywords
                                          .take(2)
                                          .join(' • '),
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color: colorScheme.onTertiaryContainer,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        for (final review in widget.cafe.reviews.take(3)) ...[
                          _ReviewCard(
                            review: review,
                            starColor: cafeTokens.ratingStar,
                          ),
                          const SizedBox(height: 10),
                        ],
                      ],
                      const SizedBox(height: 10),
                      // Personal Tasting Notes
                      Row(
                        children: [
                          Text(
                            'Personal Tasting Notes',
                            style: theme.textTheme.titleSmall,
                          ),
                          const Spacer(),
                          if (_justSavedNote)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.cloud_done_outlined,
                                  size: 15,
                                  color: colorScheme.tertiary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Saved locally',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colorScheme.tertiary,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _noteController,
                        maxLines: 3,
                        minLines: 2,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          hintText:
                              'Record bean origin, tasting notes, Wi-Fi speed, or favorite seat...',
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _hasUnsavedChanges ? _saveNote : null,
                          style: FilledButton.styleFrom(
                            backgroundColor: colorScheme.tertiary,
                            foregroundColor: colorScheme.onTertiary,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          icon: const Icon(Icons.save_rounded, size: 19),
                          label: Text(
                            _hasUnsavedChanges
                                ? 'Save Tasting Note'
                                : 'Tasting Note Up to Date',
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _AiReviewDigestCard extends StatelessWidget {
  const _AiReviewDigestCard({
    required this.summary,
    required this.isLoading,
  });

  final CafeAiSummary? summary;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                size: 17,
                color: colorScheme.tertiary,
              ),
              const SizedBox(width: 6),
              Text(
                'Gemini Review Digest',
                style: theme.textTheme.titleSmall,
              ),
              const Spacer(),
              if (summary != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: colorScheme.outlineVariant),
                  ),
                  child: Text(
                    summary!.isFromGemini ? 'Gemini • Cached' : 'Smart Digest',
                    style: theme.textTheme.labelSmall,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (isLoading || summary == null)
            const CafeShimmer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShimmerBox(width: 140, height: 12, borderRadius: 6),
                  SizedBox(height: 6),
                  ShimmerBox(height: 14, borderRadius: 6),
                  SizedBox(height: 10),
                  ShimmerBox(width: 110, height: 12, borderRadius: 6),
                  SizedBox(height: 6),
                  ShimmerBox(height: 14, borderRadius: 6),
                ],
              ),
            )
          else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.favorite_rounded,
                  size: 15,
                  color: colorScheme.tertiary,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'What People Love',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.tertiary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        summary!.whatPeopleLove,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 15,
                  color: colorScheme.secondary,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Heads Up',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.secondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        summary!.headsUp,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CafePhotoCarousel extends StatefulWidget {
  const _CafePhotoCarousel({
    required this.cafe,
    required this.cafeTokens,
  });

  final Cafe cafe;
  final CafeThemeExtension cafeTokens;

  @override
  State<_CafePhotoCarousel> createState() => _CafePhotoCarouselState();
}

class _CafePhotoCarouselState extends State<_CafePhotoCarousel> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasNetworkPhotos = widget.cafe.photoUrls.isNotEmpty;
    final itemCount = hasNetworkPhotos ? widget.cafe.photoUrls.length : 3;

    return SizedBox(
      height: 196,
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: PageView.builder(
              controller: _pageController,
              itemCount: itemCount,
              onPageChanged: (idx) => setState(() => _currentPage = idx),
              itemBuilder: (context, index) {
                if (hasNetworkPhotos) {
                  return Image.network(
                    widget.cafe.photoUrls[index],
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return const CafeShimmer(
                        child: ShimmerBox(height: 196, borderRadius: 0),
                      );
                    },
                    errorBuilder: (context, _, _) =>
                        _FallbackSlide(cafe: widget.cafe, index: index),
                  );
                }
                return _FallbackSlide(cafe: widget.cafe, index: index);
              },
            ),
          ),
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: widget.cafe.isOpen
                        ? widget.cafeTokens.openBadgeBg
                        : widget.cafeTokens.closedBadgeBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    widget.cafe.hoursLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: widget.cafe.isOpen
                          ? widget.cafeTokens.openBadgeFg
                          : widget.cafeTokens.closedBadgeFg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.star_rounded,
                        size: 15,
                        color: widget.cafeTokens.ratingStar,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${widget.cafe.rating.toStringAsFixed(1)} (${widget.cafe.reviewCount})',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (itemCount > 1)
            Positioned(
              bottom: 12,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(itemCount, (index) {
                  final active = index == _currentPage;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: active ? 20 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: active
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.48),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }
}

class _FallbackSlide extends StatelessWidget {
  const _FallbackSlide({
    required this.cafe,
    required this.index,
  });

  final Cafe cafe;
  final int index;

  @override
  Widget build(BuildContext context) {
    final labels = [
      (Icons.local_cafe_rounded, cafe.signatureDrink),
      (Icons.storefront_rounded, cafe.neighborhood),
      (
        Icons.laptop_mac_rounded,
        cafe.isWorkFriendly ? 'Work-Friendly Atmosphere' : cafe.roastProfile,
      ),
    ];
    final (icon, subtitle) = labels[index % labels.length];

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            cafe.cardTint,
            Color.lerp(cafe.cardTint, Colors.black, 0.35 + (index * 0.08)) ??
                cafe.cardTint,
          ],
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 40,
                color: Colors.white.withValues(alpha: 0.92),
              ),
              const SizedBox(height: 10),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoutePlannerCard extends StatelessWidget {
  const _RoutePlannerCard({
    required this.travelMode,
    required this.route,
    required this.isLoading,
    required this.onTravelModeChanged,
    required this.onViewRouteOnMap,
  });

  final TravelMode travelMode;
  final CafeRoute? route;
  final bool isLoading;
  final ValueChanged<TravelMode> onTravelModeChanged;
  final VoidCallback onViewRouteOnMap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.alt_route_rounded,
                size: 18,
                color: colorScheme.tertiary,
              ),
              const SizedBox(width: 8),
              Text(
                'Directions & Travel Mode',
                style: theme.textTheme.titleSmall,
              ),
              const Spacer(),
              if (isLoading)
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: colorScheme.tertiary,
                  ),
                )
              else if (route != null)
                Text(
                  '${route!.formattedDuration} • ${route!.formattedDistance}',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.tertiary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<TravelMode>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: TravelMode.walking,
                  icon: Icon(Icons.directions_walk_rounded, size: 17),
                  label: Text('Walking'),
                ),
                ButtonSegment(
                  value: TravelMode.driving,
                  icon: Icon(Icons.directions_car_rounded, size: 17),
                  label: Text('Driving'),
                ),
                ButtonSegment(
                  value: TravelMode.transit,
                  icon: Icon(Icons.directions_transit_rounded, size: 17),
                  label: Text('Transit'),
                ),
              ],
              selected: {travelMode},
              onSelectionChanged: (selection) {
                if (selection.isNotEmpty) {
                  HapticFeedback.selectionClick();
                  onTravelModeChanged(selection.first);
                }
              },
            ),
          ),
          if (route != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    route!.isApproximate
                        ? 'Estimated route polyline shown on map'
                        : 'Live route polyline drawn on map',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                TextButton.icon(
                  onPressed: onViewRouteOnMap,
                  icon: const Icon(Icons.map_rounded, size: 16),
                  label: const Text('View Route'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({
    required this.review,
    required this.starColor,
  });

  final CafeReview review;
  final Color starColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 13,
                backgroundColor: colorScheme.primaryContainer,
                child: Text(
                  review.authorName.isNotEmpty
                      ? review.authorName[0].toUpperCase()
                      : 'C',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  review.authorName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge,
                ),
              ),
              Icon(Icons.star_rounded, size: 14, color: starColor),
              const SizedBox(width: 2),
              Text(
                review.rating.toStringAsFixed(1),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                review.relativeTimeDescription,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            review.text,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionToggleButton extends StatelessWidget {
  const _ActionToggleButton({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
        decoration: BoxDecoration(
          color: isActive
              ? colorScheme.tertiaryContainer
              : colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isActive ? colorScheme.tertiary : colorScheme.outlineVariant,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17,
              color: isActive
                  ? colorScheme.onTertiaryContainer
                  : colorScheme.primary,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: isActive
                      ? colorScheme.onTertiaryContainer
                      : colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
