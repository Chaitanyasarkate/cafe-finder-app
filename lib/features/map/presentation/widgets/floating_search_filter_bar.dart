import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../cafes/domain/entities/cafe_filter.dart';

/// Floating frosted-glass search bar supporting natural-language Gemini filter
/// parsing, radius/rating/open/work-friendly filters, Meet in the Middle,
/// Coffee Crawl builder, My Saved & Coffee Log, and Light/Dark theme switch.
class FloatingSearchFilterBar extends StatefulWidget {
  const FloatingSearchFilterBar({
    super.key,
    required this.filterState,
    required this.isDarkMode,
    required this.savedCount,
    required this.crawlStopCount,
    required this.isMeetInMiddleActive,
    required this.onQueryChanged,
    required this.onSearchSubmitted,
    required this.onRadiusSelected,
    required this.onMinRatingSelected,
    required this.onToggleOpenNow,
    required this.onToggleWorkFriendly,
    required this.onToggleBookmarkedOnly,
    required this.onOpenMeetInMiddle,
    required this.onOpenCoffeeCrawl,
    required this.onThemeToggle,
    required this.onOpenSavedLog,
  });

  final CafeFilterState filterState;
  final bool isDarkMode;
  final int savedCount;
  final int crawlStopCount;
  final bool isMeetInMiddleActive;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<String> onSearchSubmitted;
  final ValueChanged<SearchRadius> onRadiusSelected;
  final ValueChanged<MinimumRating> onMinRatingSelected;
  final VoidCallback onToggleOpenNow;
  final VoidCallback onToggleWorkFriendly;
  final VoidCallback onToggleBookmarkedOnly;
  final VoidCallback onOpenMeetInMiddle;
  final VoidCallback onOpenCoffeeCrawl;
  final VoidCallback onThemeToggle;
  final VoidCallback onOpenSavedLog;

  @override
  State<FloatingSearchFilterBar> createState() =>
      _FloatingSearchFilterBarState();
}

class _FloatingSearchFilterBarState extends State<FloatingSearchFilterBar> {
  late final TextEditingController _textController;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.filterState.query);
  }

  @override
  void didUpdateWidget(covariant FloatingSearchFilterBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.filterState.query != _textController.text &&
        !FocusScope.of(context).hasFocus) {
      _textController.value = TextEditingValue(
        text: widget.filterState.query,
        selection: TextSelection.collapsed(
          offset: widget.filterState.query.length,
        ),
      );
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final cafeTokens = context.cafeTheme;

    return SafeArea(
      bottom: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: Container(
                  height: 54,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: cafeTokens.glassSurface,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.9),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: colorScheme.shadow.withValues(alpha: 0.14),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 8),
                      Icon(
                        Icons.auto_awesome_rounded,
                        color: colorScheme.tertiary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _textController,
                          onChanged: widget.onQueryChanged,
                          onSubmitted: widget.onSearchSubmitted,
                          textInputAction: TextInputAction.search,
                          style: theme.textTheme.bodyLarge,
                          decoration: InputDecoration(
                            hintText: 'Try "quiet wifi open now 5 km"...',
                            hintStyle: theme.textTheme.bodyMedium,
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            isDense: true,
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 10),
                          ),
                        ),
                      ),
                      if (_textController.text.isNotEmpty) ...[
                        IconButton(
                          tooltip: 'Parse & search',
                          onPressed: () =>
                              widget.onSearchSubmitted(_textController.text),
                          icon: Icon(
                            Icons.arrow_forward_rounded,
                            size: 19,
                            color: colorScheme.tertiary,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _textController.clear();
                            widget.onSearchSubmitted('');
                          },
                          icon: Icon(
                            Icons.close_rounded,
                            size: 19,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      _SavedLogButton(
                        count: widget.savedCount,
                        onTap: widget.onOpenSavedLog,
                      ),
                      IconButton(
                        tooltip: widget.isDarkMode
                            ? 'Switch to Light theme'
                            : 'Switch to Dark theme',
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          widget.onThemeToggle();
                        },
                        icon: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 240),
                          transitionBuilder: (child, anim) =>
                              RotationTransition(
                            turns: Tween(begin: 0.75, end: 1.0).animate(anim),
                            child: FadeTransition(opacity: anim, child: child),
                          ),
                          child: Icon(
                            widget.isDarkMode
                                ? Icons.light_mode_rounded
                                : Icons.dark_mode_rounded,
                            key: ValueKey<bool>(widget.isDarkMode),
                            size: 21,
                            color: colorScheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _ActionFeatureChip(
                  label: 'Meet in Middle',
                  icon: Icons.compare_arrows_rounded,
                  isActive: widget.isMeetInMiddleActive,
                  glassSurface: cafeTokens.glassSurface,
                  onTap: widget.onOpenMeetInMiddle,
                ),
                const SizedBox(width: 8),
                _ActionFeatureChip(
                  label: widget.crawlStopCount > 0
                      ? 'Crawl (${widget.crawlStopCount})'
                      : 'Coffee Crawl',
                  icon: Icons.route_rounded,
                  isActive: widget.crawlStopCount > 0,
                  glassSurface: cafeTokens.glassSurface,
                  onTap: widget.onOpenCoffeeCrawl,
                ),
                const SizedBox(width: 8),
                _RadiusMenuChip(
                  current: widget.filterState.radius,
                  glassSurface: cafeTokens.glassSurface,
                  onSelected: widget.onRadiusSelected,
                ),
                const SizedBox(width: 8),
                _RatingMenuChip(
                  current: widget.filterState.minRating,
                  glassSurface: cafeTokens.glassSurface,
                  onSelected: widget.onMinRatingSelected,
                ),
                const SizedBox(width: 8),
                _ToggleFilterChip(
                  label: 'Open Now',
                  icon: Icons.schedule_rounded,
                  selected: widget.filterState.openNowOnly,
                  glassSurface: cafeTokens.glassSurface,
                  onSelected: widget.onToggleOpenNow,
                ),
                const SizedBox(width: 8),
                _ToggleFilterChip(
                  label: 'Work-Friendly',
                  icon: Icons.laptop_mac_rounded,
                  selected: widget.filterState.workFriendlyOnly,
                  glassSurface: cafeTokens.glassSurface,
                  onSelected: widget.onToggleWorkFriendly,
                ),
                const SizedBox(width: 8),
                _ToggleFilterChip(
                  label: 'Saved',
                  icon: Icons.bookmark_rounded,
                  selected: widget.filterState.bookmarkedOnly,
                  glassSurface: cafeTokens.glassSurface,
                  onSelected: widget.onToggleBookmarkedOnly,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionFeatureChip extends StatelessWidget {
  const _ActionFeatureChip({
    required this.label,
    required this.icon,
    required this.isActive,
    required this.glassSurface,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isActive;
  final Color glassSurface;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ActionChip(
      avatar: Icon(
        icon,
        size: 15,
        color: isActive ? colorScheme.onTertiary : colorScheme.primary,
      ),
      label: Text(
        label,
        style: theme.textTheme.labelMedium?.copyWith(
          color: isActive ? colorScheme.onTertiary : colorScheme.onSurface,
        ),
      ),
      backgroundColor: isActive ? colorScheme.tertiary : glassSurface,
      side: BorderSide(
        color: isActive ? colorScheme.tertiary : colorScheme.outlineVariant,
      ),
      onPressed: () {
        HapticFeedback.selectionClick();
        onTap();
      },
    );
  }
}

class _RadiusMenuChip extends StatelessWidget {
  const _RadiusMenuChip({
    required this.current,
    required this.glassSurface,
    required this.onSelected,
  });

  final SearchRadius current;
  final Color glassSurface;
  final ValueChanged<SearchRadius> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isModified = current != SearchRadius.twoKm;

    return PopupMenuButton<SearchRadius>(
      tooltip: 'Search radius',
      initialValue: current,
      onSelected: (radius) {
        HapticFeedback.selectionClick();
        onSelected(radius);
      },
      itemBuilder: (context) => SearchRadius.values
          .map(
            (radius) => PopupMenuItem<SearchRadius>(
              value: radius,
              child: Row(
                children: [
                  Icon(
                    radius == current
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    size: 18,
                    color: colorScheme.tertiary,
                  ),
                  const SizedBox(width: 10),
                  Text('Within ${radius.label}'),
                ],
              ),
            ),
          )
          .toList(growable: false),
      child: Chip(
        avatar: Icon(
          Icons.radar_rounded,
          size: 15,
          color: isModified ? colorScheme.onTertiary : colorScheme.primary,
        ),
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              current.label,
              style: theme.textTheme.labelMedium?.copyWith(
                color:
                    isModified ? colorScheme.onTertiary : colorScheme.onSurface,
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color:
                  isModified ? colorScheme.onTertiary : colorScheme.onSurface,
            ),
          ],
        ),
        backgroundColor: isModified ? colorScheme.tertiary : glassSurface,
        side: BorderSide(
          color: isModified ? colorScheme.tertiary : colorScheme.outlineVariant,
        ),
      ),
    );
  }
}

class _RatingMenuChip extends StatelessWidget {
  const _RatingMenuChip({
    required this.current,
    required this.glassSurface,
    required this.onSelected,
  });

  final MinimumRating current;
  final Color glassSurface;
  final ValueChanged<MinimumRating> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isModified = current != MinimumRating.any;

    return PopupMenuButton<MinimumRating>(
      tooltip: 'Minimum rating',
      initialValue: current,
      onSelected: (rating) {
        HapticFeedback.selectionClick();
        onSelected(rating);
      },
      itemBuilder: (context) => MinimumRating.values
          .map(
            (rating) => PopupMenuItem<MinimumRating>(
              value: rating,
              child: Row(
                children: [
                  Icon(
                    rating == current
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    size: 18,
                    color: colorScheme.tertiary,
                  ),
                  const SizedBox(width: 10),
                  Text(rating.label),
                ],
              ),
            ),
          )
          .toList(growable: false),
      child: Chip(
        avatar: Icon(
          Icons.star_rounded,
          size: 15,
          color: isModified ? colorScheme.onTertiary : colorScheme.primary,
        ),
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isModified ? current.label : 'Rating',
              style: theme.textTheme.labelMedium?.copyWith(
                color:
                    isModified ? colorScheme.onTertiary : colorScheme.onSurface,
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color:
                  isModified ? colorScheme.onTertiary : colorScheme.onSurface,
            ),
          ],
        ),
        backgroundColor: isModified ? colorScheme.tertiary : glassSurface,
        side: BorderSide(
          color: isModified ? colorScheme.tertiary : colorScheme.outlineVariant,
        ),
      ),
    );
  }
}

class _ToggleFilterChip extends StatelessWidget {
  const _ToggleFilterChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.glassSurface,
    required this.onSelected,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color glassSurface;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return FilterChip(
      selected: selected,
      showCheckmark: false,
      label: Text(
        label,
        style: theme.textTheme.labelMedium?.copyWith(
          color: selected ? colorScheme.onTertiary : colorScheme.onSurface,
        ),
      ),
      avatar: Icon(
        icon,
        size: 15,
        color: selected ? colorScheme.onTertiary : colorScheme.primary,
      ),
      selectedColor: colorScheme.tertiary,
      backgroundColor: glassSurface,
      side: BorderSide(
        color: selected ? colorScheme.tertiary : colorScheme.outlineVariant,
      ),
      elevation: selected ? 2 : 0,
      onSelected: (_) {
        HapticFeedback.selectionClick();
        onSelected();
      },
    );
  }
}

class _SavedLogButton extends StatelessWidget {
  const _SavedLogButton({
    required this.count,
    required this.onTap,
  });

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return IconButton(
      tooltip: 'My Saved & Coffee Log',
      onPressed: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      icon: Badge(
        isLabelVisible: count > 0,
        label: Text('$count'),
        backgroundColor: colorScheme.tertiary,
        textColor: colorScheme.onTertiary,
        child: Icon(
          Icons.bookmarks_outlined,
          size: 21,
          color: colorScheme.primary,
        ),
      ),
    );
  }
}
