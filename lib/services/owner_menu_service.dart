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
      final id = cached.trim();
      final verify = await _db
          .from('restaurants')
          .select('id')
          .eq('id', id)
          .eq('owner_id', user.id)
          .maybeSingle();
      if (verify != null && verify['id'] != null) {
        return id;
      }
      await AppPrefs.clearOwnerRestaurantId();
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

  Future<Dish?> fetchDishById(String dishId) async {
    final row = await _db.from('dishes').select().eq('id', dishId).maybeSingle();
    if (row == null) return null;
    return Dish.fromJson(row);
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
    final user = _db.auth.currentUser;
    if (user == null) {
      throw Exception('Sign in required to upload dish media.');
    }

    // Bucket name must exist in Supabase Storage with RLS policies (see
    // supabase/migrations/*storage_dishes*.sql).
    const bucket = 'dishes';

    final ext = file.path.split('.').last;
    final filename = '${DateTime.now().millisecondsSinceEpoch}.$ext';
    final path = '$restaurantId/$filename';

    try {
      await _db.storage.from(bucket).upload(
            path,
            file,
            fileOptions: const FileOptions(upsert: true),
          );
    } on StorageException catch (e) {
      if (e.statusCode == '403') {
        throw Exception(
          'Upload blocked by Storage policy (403). In Supabase, add RLS policies '
          'for bucket "$bucket" so authenticated owners can INSERT objects under '
          '`{restaurant_id}/…`. Apply `supabase/migrations/20260209120000_storage_dishes_rls.sql`. '
          'Also ensure `restaurants.owner_id` matches your user and you can read your row.',
        );
      }
      rethrow;
    }

    return _db.storage.from(bucket).getPublicUrl(path);
  }

  Future<String> createDish({
    required String restaurantId,
    required String name,
    required num price,
    required String mediaUrl,
    required num deliveryFee,
    String? description,
    List<String> dietaryFlags = const [],
  }) async {
    final inserted = await _db.from('dishes').insert({
      'restaurant_id': restaurantId,
      'name': name,
      'description': description,
      'price': price,
      'media_url': mediaUrl,
      'delivery_fee': deliveryFee,
      'dietary_flags': dietaryFlags,
    }).select('id').single();
    return inserted['id'].toString();
  }

  Future<void> updateDish({
    required String dishId,
    required String name,
    required num price,
    required num deliveryFee,
    String? mediaUrl,
    String? description,
    List<String>? dietaryFlags,
  }) async {
    final updates = <String, dynamic>{
      'name': name,
      'price': price,
      'delivery_fee': deliveryFee,
      if (description != null) 'description': description,
      if (dietaryFlags != null) 'dietary_flags': dietaryFlags,
      if (mediaUrl != null && mediaUrl.trim().isNotEmpty) 'media_url': mediaUrl.trim(),
    };
    await _db.from('dishes').update(updates).eq('id', dishId);
  }
}

