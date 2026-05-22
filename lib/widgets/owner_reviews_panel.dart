import 'package:flutter/material.dart';

import '../services/reviews_service.dart';
import 'restaurant_rating_badge.dart';
import 'review_display.dart';

/// Restaurant overall rating + recent reviews (owner profile).
class OwnerReviewsPanel extends StatelessWidget {
  const OwnerReviewsPanel({
    super.key,
    required this.restaurantId,
  });

  final String restaurantId;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(RestaurantRatingSummary?, List<ReviewRecord>)>(
      future: _load(),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: LinearProgressIndicator(),
          );
        }

        final (summary, reviews) = snap.data!;
        if (summary == null && reviews.isEmpty) {
          return Text(
            'No ratings yet. Customers can review after delivery.',
            style: Theme.of(context).textTheme.bodySmall,
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (summary != null) ...[
              Row(
                children: [
                  Text(
                    'Overall rating',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(width: 10),
                  RestaurantRatingBadge(summary: summary),
                ],
              ),
              const SizedBox(height: 12),
            ],
            if (reviews.isNotEmpty) ...[
              Text(
                'Recent reviews',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              ...reviews.take(5).map(
                    (r) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          StarRatingDisplay(rating: r.rating, size: 18),
                          if (r.dishName != null && r.dishName!.isNotEmpty)
                            Text(
                              r.dishName!,
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          if (r.comment != null && r.comment!.trim().isNotEmpty)
                            Text(
                              r.comment!,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
                  ),
            ],
          ],
        );
      },
    );
  }

  Future<(RestaurantRatingSummary?, List<ReviewRecord>)> _load() async {
    final summary = await ReviewsService.instance.fetchRestaurantRating(restaurantId);
    final reviews = await ReviewsService.instance.fetchReviewsForRestaurant(restaurantId);
    return (summary, reviews);
  }
}
