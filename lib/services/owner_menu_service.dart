import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/dish.dart';
import 'app_prefs.dart';

class OwnerMenuService {
  OwnerMenuService._();

  static final OwnerMenuService instance = OwnerMenuService._();

  SupabaseClient get _db => Supabase.instance.client;

  /// Ensures an owner has at least one restaurant row.
  /// Returns the active/default restaurant id (and caches it in `AppPrefs`).
  Future<String?> ensureMyRestaurantExists() async {
    final user = _db.auth.currentUser;
    if (user == null) return null;

    final cached = AppPrefs.ownerRestaurantId;
    if (cached != null && cached.trim().isNotEmpty) {
      return cached.trim();
    }

    final rows =
        await _db.from('restaurants').select('id').eq('owner_id', user.id).limit(1);
    final existingId = (rows as List)
        .map((e) => (e as Map<String, dynamic>)['id']?.toString())
        .whereType<String>()
        .firstWhere((s) => s.trim().isNotEmpty, orElse: () => '');

    if (existingId.trim().isNotEmpty) {
      await AppPrefs.setOwnerRestaurantId(existingId.trim());
      return existingId.trim();
    }

    final nameMeta = user.userMetadata?['name']?.toString();
    final displayName = (nameMeta != null && nameMeta.trim().isNotEmpty)
        ? nameMeta.trim()
        : (user.email ?? 'Owner');

    // Insert a minimal restaurant. If your DB has more NOT NULL columns,
    // add defaults here (e.g. lat/lng).
    final inserted = await _db.from('restaurants').insert({
      'owner_id': user.id,
      'name': '$displayName Restaurant',
      'lat': 0.0,
      'lng': 0.0,
    }).select('id').single();

    final id = inserted['id']?.toString();
    if (id != null && id.trim().isNotEmpty) {
      await AppPrefs.setOwnerRestaurantId(id.trim());
      return id.trim();
    }
    return null;
  }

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

