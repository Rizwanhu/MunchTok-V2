import 'package:flutter/material.dart';

import '../services/reviews_service.dart';

class RestaurantRatingBadge extends StatelessWidget {
  const RestaurantRatingBadge({
    super.key,
    required this.summary,
    this.compact = false,
    this.light = false,
  });

  final RestaurantRatingSummary? summary;
  final bool compact;
  final bool light;

  @override
  Widget build(BuildContext context) {
    if (summary == null || summary!.count == 0) {
      return const SizedBox.shrink();
    }

    final avg = summary!.average;
    final textColor = light ? Colors.white.withValues(alpha: 0.9) : null;

    if (compact) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star, size: 14, color: Colors.amber.shade600),
          const SizedBox(width: 2),
          Text(
            avg.toStringAsFixed(1),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
          ),
        ],
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.star, size: 16, color: Colors.amber.shade600),
        const SizedBox(width: 4),
        Text(
          '${avg.toStringAsFixed(1)} (${summary!.count})',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
        ),
      ],
    );
  }
}
