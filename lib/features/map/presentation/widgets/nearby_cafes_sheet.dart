import 'package:material_ui/material_ui.dart';

import '../../../cafes/domain/entities/cafe.dart';
import '../../../cafes/domain/entities/cafe_user_record.dart';
import '../../../cafes/presentation/widgets/cafe_card.dart';
import '../../../cafes/presentation/widgets/cafe_card_shimmer.dart';

/// Smooth Material 3 [DraggableScrollableSheet] listing nearby cafés with
/// shimmer loading skeletons, pull/button refresh, and synchronized selection.
class NearbyCafesSheet extends StatelessWidget {
  const NearbyCafesSheet({
    super.key,
    required this.sheetController,
    required this.cafes,
    required this.selectedCafeId,
    required this.isLoading,
    required this.hasActiveFilters,
    required this.recordLookup,
    required this.onCafeTapped,
    required this.onBookmarkToggle,
    required this.onRefresh,
    required this.onClearFilters,
    this.errorMessage,
  });

  static const double minExtent = 0.16;
  static const double initialExtent = 0.38;
  static const double maxExtent = 0.85;

  final DraggableScrollableController sheetController;
  final List<Cafe> cafes;
  final String? selectedCafeId;
  final bool isLoading;
  final bool hasActiveFilters;
  final String? errorMessage;
  final CafeUserRecord Function(String cafeId) recordLookup;
  final ValueChanged<Cafe> onCafeTapped;
  final ValueChanged<String> onBookmarkToggle;
  final VoidCallback onRefresh;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return DraggableScrollableSheet(
      controller: sheetController,
      initialChildSize: initialExtent,
      minChildSize: minExtent,
      maxChildSize: maxExtent,
      snap: true,
      snapSizes: const [minExtent, initialExtent, maxExtent],
      builder: (context, scrollController) {
        return DecoratedBox(
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(
              top: BorderSide(color: colorScheme.outlineVariant),
            ),
            boxShadow: [
              BoxShadow(
                color: colorScheme.shadow.withValues(alpha: 0.2),
                blurRadius: 24,
                offset: const Offset(0, -6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            child: CustomScrollView(
              controller: scrollController,
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                SliverToBoxAdapter(
                  child: _SheetHeader(
                    cafeCount: cafes.length,
                    isLoading: isLoading,
                    onRefresh: onRefresh,
                  ),
                ),
                if (isLoading)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                    sliver: SliverList.separated(
                      itemCount: 4,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (_, _) => const CafeCardShimmer(),
                    ),
                  )
                else if (errorMessage != null && cafes.isEmpty)
                  SliverToBoxAdapter(
                    child: _ErrorResultsState(
                      message: errorMessage!,
                      onRetry: onRefresh,
                    ),
                  )
                else if (cafes.isEmpty)
                  SliverToBoxAdapter(
                    child: _EmptyResultsState(
                      hasActiveFilters: hasActiveFilters,
                      onClearFilters: onClearFilters,
                    ),
                  )
                else
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      4,
                      16,
                      24 + MediaQuery.paddingOf(context).bottom,
                    ),
                    sliver: SliverList.separated(
                      itemCount: cafes.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final cafe = cafes[index];
                        return CafeCard(
                          cafe: cafe,
                          userRecord: recordLookup(cafe.id),
                          isSelected: cafe.id == selectedCafeId,
                          onTap: () => onCafeTapped(cafe),
                          onBookmarkToggle: () => onBookmarkToggle(cafe.id),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({
    required this.cafeCount,
    required this.isLoading,
    required this.onRefresh,
  });

  final int cafeCount;
  final bool isLoading;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 12, 10),
      child: Column(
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
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nearby Cafés',
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isLoading
                          ? 'Steeping local roasters...'
                          : '$cafeCount ${cafeCount == 1 ? 'spot' : 'spots'} within walking distance',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Refresh nearby cafés',
                onPressed: isLoading ? null : onRefresh,
                icon: isLoading
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colorScheme.tertiary,
                        ),
                      )
                    : Icon(
                        Icons.refresh_rounded,
                        color: colorScheme.primary,
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyResultsState extends StatelessWidget {
  const _EmptyResultsState({
    required this.hasActiveFilters,
    required this.onClearFilters,
  });

  final bool hasActiveFilters;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 36),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: colorScheme.outlineVariant),
        ),
        child: Column(
          children: [
            Icon(
              Icons.coffee_outlined,
              size: 38,
              color: colorScheme.secondary,
            ),
            const SizedBox(height: 10),
            Text(
              'No cafés match your brew filter',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'Try clearing your search or switching filter chips to explore nearby roasters.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            if (hasActiveFilters) ...[
              const SizedBox(height: 14),
              FilledButton.tonalIcon(
                onPressed: onClearFilters,
                icon: const Icon(Icons.filter_alt_off_rounded, size: 18),
                label: const Text('Reset Filters'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ErrorResultsState extends StatelessWidget {
  const _ErrorResultsState({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 36),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: colorScheme.errorContainer.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: colorScheme.error.withValues(alpha: 0.35)),
        ),
        child: Column(
          children: [
            Icon(
              Icons.wifi_off_rounded,
              size: 36,
              color: colorScheme.error,
            ),
            const SizedBox(height: 10),
            Text(
              'Unable to load nearby cafés',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 14),
            FilledButton.tonalIcon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
