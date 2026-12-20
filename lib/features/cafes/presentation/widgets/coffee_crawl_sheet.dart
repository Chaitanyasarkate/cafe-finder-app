import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/cafe.dart';
import '../../domain/entities/cafe_route.dart';
import '../controllers/cafe_discovery_controller.dart';
import '../utils/cafe_share_helper.dart';

/// Multi-stop "Coffee Crawl" route builder allowing users to add, reorder,
/// compute a multi-stop route polyline, and share the itinerary.
class CoffeeCrawlSheet extends StatelessWidget {
  const CoffeeCrawlSheet({
    super.key,
    required this.controller,
  });

  final CafeDiscoveryController controller;

  static Future<void> show(
    BuildContext context, {
    required CafeDiscoveryController controller,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CoffeeCrawlSheet(controller: controller),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: colorScheme.outlineVariant)),
          ),
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              final stops = controller.crawlStops;
              final availableToAdd = controller.allCafes
                  .where((c) => !controller.isInCrawl(c.id))
                  .take(6)
                  .toList(growable: false);
              final activeRoute = controller.activeRoute;
              final isCrawlRoute =
                  activeRoute?.cafeId.startsWith('crawl_') == true;

              return ListView(
                controller: scrollController,
                padding: EdgeInsets.fromLTRB(
                  20,
                  12,
                  20,
                  24 + MediaQuery.paddingOf(context).bottom,
                ),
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
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          Icons.route_rounded,
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Coffee Crawl Builder',
                              style: theme.textTheme.headlineSmall,
                            ),
                            Text(
                              '${stops.length} ${stops.length == 1 ? 'stop' : 'stops'} queued • drag to reorder',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      if (stops.isNotEmpty)
                        TextButton(
                          onPressed: controller.clearCrawl,
                          child: const Text('Clear'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (stops.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: colorScheme.outlineVariant),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.local_cafe_outlined,
                            size: 36,
                            color: colorScheme.secondary,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Start your tasting crawl',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tap cafés below or use "+ Crawl" in any café detail sheet to build a multi-stop route.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    )
                  else ...[
                    ReorderableListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: stops.length,
                      onReorderItem: controller.reorderCrawlStop,
                      itemBuilder: (context, index) {
                        final cafe = stops[index];
                        return Card(
                          key: ValueKey<String>(cafe.id),
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: colorScheme.tertiary,
                              foregroundColor: colorScheme.onTertiary,
                              radius: 15,
                              child: Text(
                                '${index + 1}',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: colorScheme.onTertiary,
                                ),
                              ),
                            ),
                            title: Text(
                              cafe.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              '${cafe.neighborhood} • ${cafe.formattedDistance}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Remove stop',
                                  onPressed: () =>
                                      controller.removeCrawlStop(cafe.id),
                                  icon: const Icon(Icons.close_rounded, size: 19),
                                ),
                                const Icon(Icons.drag_handle_rounded),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 8),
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
                            icon:
                                Icon(Icons.directions_transit_rounded, size: 17),
                            label: Text('Transit'),
                          ),
                        ],
                        selected: {controller.travelMode},
                        onSelectionChanged: (sel) {
                          if (sel.isNotEmpty) {
                            controller.setTravelMode(sel.first);
                          }
                        },
                      ),
                    ),
                    if (isCrawlRoute && activeRoute != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colorScheme.tertiaryContainer,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.directions_rounded,
                              color: colorScheme.onTertiaryContainer,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Total Crawl: ${activeRoute.formattedDuration} • ${activeRoute.formattedDistance}',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: colorScheme.onTertiaryContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final text =
                                  CafeShareHelper.buildCoffeeCrawlShareText(
                                stops: stops,
                                route: isCrawlRoute ? activeRoute : null,
                              );
                              await CafeShareHelper.shareText(
                                text,
                                subject: 'Coffee Crawl Itinerary',
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            icon: const Icon(Icons.share_rounded, size: 18),
                            label: const Text('Share'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: FilledButton.icon(
                            onPressed: controller.isLoadingRoute
                                ? null
                                : () async {
                                    HapticFeedback.lightImpact();
                                    await controller.computeCrawlRoute();
                                    if (context.mounted) {
                                      Navigator.of(context).pop();
                                    }
                                  },
                            style: FilledButton.styleFrom(
                              backgroundColor: colorScheme.tertiary,
                              foregroundColor: colorScheme.onTertiary,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            icon: const Icon(Icons.map_rounded, size: 19),
                            label: Text(
                              controller.isLoadingRoute
                                  ? 'Routing...'
                                  : 'Build Crawl Route',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (availableToAdd.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(
                      'Add Nearby Stops',
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: availableToAdd
                          .map(
                            (Cafe cafe) => ActionChip(
                              avatar: const Icon(Icons.add_rounded, size: 16),
                              label: Text(cafe.name),
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                controller.toggleCrawlStop(cafe);
                              },
                            ),
                          )
                          .toList(growable: false),
                    ),
                  ],
                ],
              );
            },
          ),
        );
      },
    );
  }
}
