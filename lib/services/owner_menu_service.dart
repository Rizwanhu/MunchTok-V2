import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/dish.dart';

class OwnerMenuService {
  OwnerMenuService._();

  static final OwnerMenuService instance = OwnerMenuService._();

  SupabaseClient get _db => Supabase.instance.client;

  Future<List<String>> fetchMyRestaurantIds() async {
    final user = _db.auth.currentUser;
    if (user == null) return const [];

    final rows = await _db.from('restaurants').select('id').eq('owner_id', user.id);
    return (rows as List)
        .map((e) => (e as Map<String, dynamic>)['id']?.toString())
        .whereType<String>()
        .where((s) => s.trim().isNotEmpty)
        .toList();
  }

  Future<List<Dish>> fetchByRestaurant(String restaurantId, {int limit = 100}) async {
    final rows = await _db
        .from('dishes')
        .select()
        .eq('restaurant_id', restaurantId)
        .order('created_at', ascending: false)
        .limit(limit);
    return (rows as List).map((e) => Dish.fromJson(e)).toList();
  }

  Future<List<Dish>> fetchMyDishes({int limit = 100}) async {
    final restaurantIds = await fetchMyRestaurantIds();
    if (restaurantIds.isEmpty) return const [];

    final rows = await _db
        .from('dishes')
        .select()
        .inFilter('restaurant_id', restaurantIds)
        .order('created_at', ascending: false)
        .limit(limit);

    return (rows as List).map((e) => Dish.fromJson(e)).toList();
  }

  Future<String> uploadDishMedia({
    required String restaurantId,
    required File file,
  }) async {
    // Bucket name must exist in Supabase Storage.
    // For demo: create a bucket called `dishes` (public).
    const bucket = 'dishes';

    final ext = file.path.split('.').last;
    final filename = '${DateTime.now().millisecondsSinceEpoch}.$ext';
    final path = '$restaurantId/$filename';

    await _db.storage.from(bucket).upload(path, file);
    return _db.storage.from(bucket).getPublicUrl(path);
  }

  Future<void> createDish({
    required String restaurantId,
    required String name,
    required num price,
    required String mediaUrl,
    String? description,
    List<String> dietaryFlags = const [],
  }) async {
    await _db.from('dishes').insert({
      'restaurant_id': restaurantId,
      'name': name,
      'description': description,
      'price': price,
      'media_url': mediaUrl,
      'dietary_flags': dietaryFlags,
    });
  }
}

