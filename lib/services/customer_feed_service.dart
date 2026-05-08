import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/feed_reel.dart';

class CustomerFeedService {
  CustomerFeedService._();

  static final CustomerFeedService instance = CustomerFeedService._();

  SupabaseClient get _db => Supabase.instance.client;

  Future<List<FeedReel>> fetchFeed({int limit = 50}) async {
    // Requires a foreign key from dishes.restaurant_id -> restaurants.id
    // so Supabase can embed `restaurants(name)` in the select.
    final rows = await _db
        .from('dishes')
        .select(
          'id, restaurant_id, name, description, price, media_url, dietary_flags, created_at, restaurants(name)',
        )
        .order('created_at', ascending: false)
        .limit(limit);

    return (rows as List)
        .whereType<Map<String, dynamic>>()
        .map(FeedReel.fromSupabaseRow)
        .where((r) => r.dish.mediaUrl.trim().isNotEmpty)
        .toList();
  }
}

