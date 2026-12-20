import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../controllers/cafe_discovery_controller.dart';

/// Modal sheet enabling two people to enter locations, compute a geographic
/// midpoint, and discover cafés near the center.
class MeetInMiddleSheet extends StatefulWidget {
  const MeetInMiddleSheet({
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
      builder: (_) => MeetInMiddleSheet(controller: controller),
    );
  }

  @override
  State<MeetInMiddleSheet> createState() => _MeetInMiddleSheetState();
}

class _MeetInMiddleSheetState extends State<MeetInMiddleSheet> {
  final TextEditingController _locationAController =
      TextEditingController(text: 'My Location');
  final TextEditingController _locationBController = TextEditingController();
  bool _isResolving = false;
  String? _errorText;

  @override
  void dispose() {
    _locationAController.dispose();
    _locationBController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final locB = _locationBController.text.trim();
    if (locB.isEmpty) {
      setState(() => _errorText = 'Enter a second neighborhood, address, or lat,lng.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isResolving = true;
      _errorText = null;
    });

    final ok = await widget.controller.applyMeetInMiddle(
      locationA: _locationAController.text,
      locationB: locB,
    );

    if (!mounted) return;
    if (!ok) {
      setState(() {
        _isResolving = false;
        _errorText = 'Could not resolve one of those locations. Try another landmark.';
      });
      return;
    }

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: colorScheme.outlineVariant)),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            24 + MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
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
                      color: colorScheme.tertiaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.compare_arrows_rounded,
                      color: colorScheme.onTertiaryContainer,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Meet in the Middle',
                          style: theme.textTheme.headlineSmall,
                        ),
                        Text(
                          'Find cafés halfway between two spots',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text('Starting Point A', style: theme.textTheme.labelLarge),
              const SizedBox(height: 6),
              TextField(
                controller: _locationAController,
                decoration: InputDecoration(
                  hintText: 'My Location or address / lat, lng',
                  prefixIcon: const Icon(Icons.person_pin_circle_outlined),
                  suffixIcon: IconButton(
                    tooltip: 'Use live GPS',
                    onPressed: () {
                      _locationAController.text = 'My Location';
                    },
                    icon: const Icon(Icons.my_location_rounded, size: 19),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text('Friend\'s Location B', style: theme.textTheme.labelLarge),
              const SizedBox(height: 6),
              TextField(
                controller: _locationBController,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _submit(),
                decoration: const InputDecoration(
                  hintText: 'Neighborhood, landmark, or lat, lng',
                  prefixIcon: Icon(Icons.place_outlined),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final preset in const [
                    'Mission District',
                    'Hayes Valley',
                    'North Beach',
                  ])
                    ActionChip(
                      label: Text(preset),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        _locationBController.text = preset;
                      },
                    ),
                ],
              ),
              if (_errorText != null) ...[
                const SizedBox(height: 10),
                Text(
                  _errorText!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.error,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  if (widget.controller.isMeetInMiddleActive) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isResolving
                            ? null
                            : () async {
                                await widget.controller.clearMeetInMiddle();
                                if (context.mounted) Navigator.of(context).pop();
                              },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text('Reset Midpoint'),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: _isResolving ? null : _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: colorScheme.tertiary,
                        foregroundColor: colorScheme.onTertiary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: _isResolving
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: colorScheme.onTertiary,
                              ),
                            )
                          : const Icon(Icons.explore_rounded, size: 19),
                      label: Text(
                        _isResolving
                            ? 'Finding Midpoint...'
                            : 'Find Midpoint Cafés',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
