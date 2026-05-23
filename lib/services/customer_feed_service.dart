import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/feed_reel.dart';
import 'promo_service.dart';
import 'reviews_service.dart';

class CustomerFeedService {
  CustomerFeedService._();

  static final CustomerFeedService instance = CustomerFeedService._();

  SupabaseClient get _db => Supabase.instance.client;

  Future<List<FeedReel>> fetchFeed({int limit = 50}) async {
    // Requires FK dishes.restaurant_id -> restaurants.id for `restaurants(name)`.
    List<dynamic> rows;
    try {
      rows = await _db
          .from('dishes')
          .select(
            'id, restaurant_id, name, description, price, delivery_fee, media_url, dietary_flags, cuisine, popularity_score, created_at, restaurants(name)',
          )
          .order('created_at', ascending: false)
          .limit(limit);
    } catch (_) {
      rows = await _db
          .from('dishes')
          .select(
            'id, restaurant_id, name, description, price, media_url, dietary_flags, created_at, restaurants(name)',
          )
          .order('created_at', ascending: false)
          .limit(limit);
    }

    final parsed = rows
        .whereType<Map<String, dynamic>>()
        .map((row) => FeedReel.fromSupabaseRow(row))
        .where((r) => r.dish.mediaUrl.trim().isNotEmpty)
        .toList();

    final restaurantIds =
        parsed.map((r) => r.dish.restaurantId).where((id) => id.isNotEmpty).toSet().toList();
    final ratings = await ReviewsService.instance.fetchRatingsForRestaurants(restaurantIds);

    final dishIds = parsed.map((r) => r.dish.id).toList();
    final promos = await PromoService.instance.fetchActiveForDishes(dishIds);

    return parsed
        .map(
          (r) => FeedReel(
            dish: r.dish.withPromo(promos[r.dish.id]),
            restaurantName: r.restaurantName,
            restaurantRating: ratings[r.dish.restaurantId],
          ),
        )
        .toList();
  }
}

