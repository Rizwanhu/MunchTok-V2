import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/restaurant.dart';

class RestaurantsService {
  RestaurantsService._();

  static final RestaurantsService instance = RestaurantsService._();

  SupabaseClient get _db => Supabase.instance.client;

  Future<Restaurant?> fetchById(String restaurantId) async {
    final row = await _db
        .from('restaurants')
        .select('id, owner_id, name, lat, lng')
        .eq('id', restaurantId)
        .maybeSingle();
    if (row == null) return null;
    return Restaurant.fromJson(row);
  }

  Future<Restaurant?> fetchMyRestaurant() async {
    final user = _db.auth.currentUser;
    if (user == null) return null;

    final row = await _db
        .from('restaurants')
        .select('id, owner_id, name, lat, lng')
        .eq('owner_id', user.id)
        .order('created_at', ascending: true)
        .limit(1)
        .maybeSingle();
    if (row == null) return null;
    return Restaurant.fromJson(row);
  }

  Future<Restaurant?> fetchMyRestaurantById(String restaurantId) async {
    final user = _db.auth.currentUser;
    if (user == null) return null;

    final row = await _db
        .from('restaurants')
        .select('id, owner_id, name, lat, lng')
        .eq('id', restaurantId)
        .eq('owner_id', user.id)
        .maybeSingle();
    if (row == null) return null;
    return Restaurant.fromJson(row);
  }

  Future<void> updateRestaurant({
    required String restaurantId,
    required String name,
    required double lat,
    required double lng,
  }) async {
    final user = _db.auth.currentUser;
    if (user == null) {
      throw StateError('Not logged in');
    }

    await _db
        .from('restaurants')
        .update({
          'name': name.trim(),
          'lat': lat,
          'lng': lng,
        })
        .eq('id', restaurantId)
        .eq('owner_id', user.id);
  }
}
