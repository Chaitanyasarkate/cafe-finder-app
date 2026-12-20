import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/cafe_shimmer.dart';

/// Skeleton loading card matching [CafeCard] proportions.
class CafeCardShimmer extends StatelessWidget {
  const CafeCardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: CafeShimmer(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ShimmerBox(width: 68, height: 68, borderRadius: 16),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: ShimmerBox(height: 16, borderRadius: 6),
                      ),
                      const SizedBox(width: 24),
                      const ShimmerBox(width: 28, height: 28, borderRadius: 14),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const ShimmerBox(width: 150, height: 12, borderRadius: 6),
                  const SizedBox(height: 12),
                  Row(
                    children: const [
                      ShimmerBox(width: 66, height: 22, borderRadius: 12),
                      SizedBox(width: 8),
                      ShimmerBox(width: 58, height: 22, borderRadius: 12),
                      SizedBox(width: 8),
                      ShimmerBox(width: 54, height: 22, borderRadius: 12),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
