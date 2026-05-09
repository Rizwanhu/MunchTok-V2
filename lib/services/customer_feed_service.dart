import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/feed_reel.dart';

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
            'id, restaurant_id, name, description, price, media_url, dietary_flags, cuisine, popularity_score, created_at, restaurants(name)',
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

    return rows
        .whereType<Map<String, dynamic>>()
        .map(FeedReel.fromSupabaseRow)
        .where((r) => r.dish.mediaUrl.trim().isNotEmpty)
        .toList();
  }
}

