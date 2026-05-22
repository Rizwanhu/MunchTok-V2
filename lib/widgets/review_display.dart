import 'package:flutter/material.dart';

import '../services/reviews_service.dart';

/// Read-only star row (1–5).
class StarRatingDisplay extends StatelessWidget {
  const StarRatingDisplay({
    super.key,
    required this.rating,
    this.size = 22,
  });

  final int rating;
  final double size;

  @override
  Widget build(BuildContext context) {
    final r = rating.clamp(0, 5);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        return Icon(
          i < r ? Icons.star : Icons.star_border,
          color: Colors.amber.shade600,
          size: size,
        );
      }),
    );
  }
}

/// Customer review on an order (owner or customer read-only view).
class OrderReviewDisplay extends StatelessWidget {
  const OrderReviewDisplay({
    super.key,
    required this.review,
    this.title = 'Customer review',
  });

  final ReviewRecord review;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        StarRatingDisplay(rating: review.rating),
        if (review.comment != null && review.comment!.trim().isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            review.comment!,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ],
    );
  }
}
