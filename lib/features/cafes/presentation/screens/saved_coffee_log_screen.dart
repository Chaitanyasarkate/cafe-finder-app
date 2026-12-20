import 'package:material_ui/material_ui.dart';

import '../../domain/entities/cafe.dart';
import '../../domain/entities/cafe_user_record.dart';
import '../controllers/cafe_discovery_controller.dart';
import '../utils/cafe_share_helper.dart';
import '../widgets/cafe_card.dart';
import '../widgets/cafe_detail_sheet.dart';

enum _LogTab { all, bookmarked, visitedAndNotes }

/// Dedicated offline-ready "My Saved & Coffee Log" screen displaying
/// bookmarked cafés and visited tasting notes from local persistence.
class SavedCoffeeLogScreen extends StatefulWidget {
  const SavedCoffeeLogScreen({
    super.key,
    required this.controller,
  });

  final CafeDiscoveryController controller;

  @override
  State<SavedCoffeeLogScreen> createState() => _SavedCoffeeLogScreenState();
}

class _SavedCoffeeLogScreenState extends State<SavedCoffeeLogScreen> {
  _LogTab _selectedTab = _LogTab.all;
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Saved & Coffee Log'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Chip(
              avatar: Icon(
                Icons.offline_pin_outlined,
                size: 15,
                color: colorScheme.tertiary,
              ),
              label: Text(
                'Offline Ready',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurface,
                ),
              ),
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final allEntries = widget.controller.offlineCoffeeLogEntries;
          final filtered = _applyTabAndSearch(allEntries);

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _LogStatCard(
                            icon: Icons.bookmark_rounded,
                            value: '${widget.controller.bookmarkedCount}',
                            label: 'Bookmarked',
                          ),
                          const SizedBox(width: 10),
                          _LogStatCard(
                            icon: Icons.check_circle_rounded,
                            value: '${widget.controller.visitedCount}',
                            label: 'Visited',
                          ),
                          const SizedBox(width: 10),
                          _LogStatCard(
                            icon: Icons.edit_note_rounded,
                            value: '${widget.controller.notedCount}',
                            label: 'Tasting Notes',
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        onChanged: (v) => setState(() => _search = v),
                        decoration: const InputDecoration(
                          hintText: 'Search saved cafés or tasting notes...',
                          prefixIcon: Icon(Icons.search_rounded),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<_LogTab>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(
                              value: _LogTab.all,
                              label: Text('All'),
                            ),
                            ButtonSegment(
                              value: _LogTab.bookmarked,
                              label: Text('Bookmarked'),
                            ),
                            ButtonSegment(
                              value: _LogTab.visitedAndNotes,
                              label: Text('Visited & Notes'),
                            ),
                          ],
                          selected: {_selectedTab},
                          onSelectionChanged: (sel) {
                            if (sel.isNotEmpty) {
                              setState(() => _selectedTab = sel.first);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (filtered.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.menu_book_rounded,
                            size: 48,
                            color: colorScheme.secondary,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            allEntries.isEmpty
                                ? 'Your Coffee Log is empty'
                                : 'No matching entries',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            allEntries.isEmpty
                                ? 'Bookmark cafés or record tasting notes on the map to access them anytime, even offline.'
                                : 'Try clearing your search or switching tabs.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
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
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final entry = filtered[index];
                      return Column(
                        children: [
                          CafeCard(
                            cafe: entry.cafe,
                            userRecord: entry.record,
                            isSelected:
                                entry.cafe.id == widget.controller.selectedCafeId,
                            onTap: () => CafeDetailSheet.show(
                              context,
                              cafe: entry.cafe,
                              controller: widget.controller,
                            ),
                            onBookmarkToggle: () => widget.controller
                                .toggleBookmark(entry.cafe.id, cafe: entry.cafe),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton.icon(
                                onPressed: () async {
                                  final text =
                                      CafeShareHelper.buildCafeShareText(
                                    entry.cafe,
                                    tastingNote: entry.record.tastingNote,
                                  );
                                  await CafeShareHelper.shareText(
                                    text,
                                    subject: entry.cafe.name,
                                  );
                                },
                                icon: const Icon(Icons.share_rounded, size: 16),
                                label: const Text('Share'),
                              ),
                              TextButton.icon(
                                onPressed: () => CafeDetailSheet.show(
                                  context,
                                  cafe: entry.cafe,
                                  controller: widget.controller,
                                ),
                                icon: const Icon(
                                  Icons.edit_note_rounded,
                                  size: 17,
                                ),
                                label: Text(
                                  entry.record.hasTastingNote
                                      ? 'Edit Note'
                                      : 'Add Note',
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  List<({Cafe cafe, CafeUserRecord record})> _applyTabAndSearch(
    List<({Cafe cafe, CafeUserRecord record})> entries,
  ) {
    final q = _search.trim().toLowerCase();
    return entries.where((entry) {
      final matchesTab = switch (_selectedTab) {
        _LogTab.all => true,
        _LogTab.bookmarked => entry.record.isBookmarked,
        _LogTab.visitedAndNotes =>
          entry.record.isVisited || entry.record.hasTastingNote,
      };
      if (!matchesTab) return false;
      if (q.isEmpty) return true;
      return entry.cafe.name.toLowerCase().contains(q) ||
          entry.cafe.neighborhood.toLowerCase().contains(q) ||
          entry.record.tastingNote.toLowerCase().contains(q);
    }).toList(growable: false);
  }
}

class _LogStatCard extends StatelessWidget {
  const _LogStatCard({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colorScheme.outlineVariant),
        ),
        child: Column(
          children: [
            Icon(icon, size: 20, color: colorScheme.tertiary),
            const SizedBox(height: 6),
            Text(value, style: theme.textTheme.titleLarge),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }
}
