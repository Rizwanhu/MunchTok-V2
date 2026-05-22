import 'package:supabase_flutter/supabase_flutter.dart';

class RestaurantRatingSummary {
  const RestaurantRatingSummary({
    required this.average,
    required this.count,
  });

  final double average;
  final int count;
}

class ReviewRecord {
  const ReviewRecord({
    required this.id,
    required this.orderId,
    required this.rating,
    this.comment,
    this.dishId,
    this.dishName,
    this.createdAt,
  });

  final String id;
  final String orderId;
  final int rating;
  final String? comment;
  final String? dishId;
  final String? dishName;
  final DateTime? createdAt;

  factory ReviewRecord.fromJson(Map<String, dynamic> json) {
    final dish = json['dishes'];
    return ReviewRecord(
      id: json['id'].toString(),
      orderId: json['order_id'].toString(),
      rating: (json['rating'] as num?)?.toInt() ?? 0,
      comment: json['comment']?.toString(),
      dishId: json['dish_id']?.toString(),
      dishName: dish is Map ? dish['name']?.toString() : null,
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()),
    );
  }
}

class ReviewsService {
  ReviewsService._();

  static final ReviewsService instance = ReviewsService._();

  SupabaseClient get _db => Supabase.instance.client;

  Future<ReviewRecord?> fetchReviewForOrder({
    required String orderId,
    required String customerId,
  }) async {
    final row = await _db
        .from('reviews')
        .select('id, order_id, rating, comment, dish_id, created_at, dishes(name)')
        .eq('order_id', orderId)
        .eq('customer_id', customerId)
        .maybeSingle();
    if (row == null) return null;
    return ReviewRecord.fromJson(row);
  }

  /// Review left for this order (for owner / any viewer).
  Future<ReviewRecord?> fetchReviewForOrderId(String orderId) async {
    final row = await _db
        .from('reviews')
        .select('id, order_id, rating, comment, dish_id, created_at, dishes(name)')
        .eq('order_id', orderId)
        .maybeSingle();
    if (row == null) return null;
    return ReviewRecord.fromJson(row);
  }

  Future<List<ReviewRecord>> fetchReviewsForRestaurant(
    String restaurantId, {
    int limit = 20,
  }) async {
    final rows = await _db
        .from('reviews')
        .select('id, order_id, rating, comment, dish_id, created_at, dishes!inner(name, restaurant_id)')
        .eq('dishes.restaurant_id', restaurantId)
        .order('created_at', ascending: false)
        .limit(limit);

    return (rows as List)
        .map((e) => ReviewRecord.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Map<String, RestaurantRatingSummary>> fetchRatingsForDishes(
    List<String> dishIds,
  ) async {
    final ids = dishIds.where((id) => id.trim().isNotEmpty).toSet().toList();
    if (ids.isEmpty) return {};

    final rows = await _db
        .from('reviews')
        .select('rating, dish_id')
        .inFilter('dish_id', ids);

    final buckets = <String, List<int>>{};
    for (final raw in rows as List) {
      final row = raw as Map<String, dynamic>;
      final dishId = row['dish_id']?.toString();
      if (dishId == null || !ids.contains(dishId)) continue;
      final rating = (row['rating'] as num?)?.toInt();
      if (rating == null || rating < 1 || rating > 5) continue;
      buckets.putIfAbsent(dishId, () => []).add(rating);
    }

    final out = <String, RestaurantRatingSummary>{};
    for (final entry in buckets.entries) {
      final list = entry.value;
      final sum = list.fold<int>(0, (a, b) => a + b);
      out[entry.key] = RestaurantRatingSummary(
        average: sum / list.length,
        count: list.length,
      );
    }
    return out;
  }

  Future<void> submitReview({
    required String orderId,
    required String dishId,
    required String customerId,
    required int rating,
    String? comment,
  }) async {
    if (rating < 1 || rating > 5) {
      throw ArgumentError('Rating must be between 1 and 5');
    }

    await _db.from('reviews').insert({
      'order_id': orderId,
      'dish_id': dishId,
      'customer_id': customerId,
      'rating': rating,
      if (comment != null && comment.trim().isNotEmpty) 'comment': comment.trim(),
    });
  }

  /// Average star rating for a restaurant (all reviews on its dishes).
  Future<RestaurantRatingSummary?> fetchRestaurantRating(String restaurantId) async {
    final rows = await _db
        .from('reviews')
        .select('rating, dishes!inner(restaurant_id)')
        .eq('dishes.restaurant_id', restaurantId);

    final ratings = (rows as List)
        .map((e) => (e as Map<String, dynamic>)['rating'] as num?)
        .whereType<num>()
        .map((n) => n.toInt())
        .where((r) => r >= 1 && r <= 5)
        .toList();

    if (ratings.isEmpty) return null;

    final sum = ratings.fold<int>(0, (a, b) => a + b);
    return RestaurantRatingSummary(
      average: sum / ratings.length,
      count: ratings.length,
    );
  }

  Future<Map<String, RestaurantRatingSummary>> fetchRatingsForRestaurants(
    List<String> restaurantIds,
  ) async {
    final ids = restaurantIds.where((id) => id.trim().isNotEmpty).toSet().toList();
    if (ids.isEmpty) return {};

    final rows = await _db
        .from('reviews')
        .select('rating, dishes!inner(restaurant_id)');

    final buckets = <String, List<int>>{};
    for (final raw in rows as List) {
      final row = raw as Map<String, dynamic>;
      final dish = row['dishes'];
      if (dish is! Map) continue;
      final restId = dish['restaurant_id']?.toString();
      if (restId == null || !ids.contains(restId)) continue;
      final rating = (row['rating'] as num?)?.toInt();
      if (rating == null || rating < 1 || rating > 5) continue;
      buckets.putIfAbsent(restId, () => []).add(rating);
    }

    final out = <String, RestaurantRatingSummary>{};
    for (final entry in buckets.entries) {
      final list = entry.value;
      final sum = list.fold<int>(0, (a, b) => a + b);
      out[entry.key] = RestaurantRatingSummary(
        average: sum / list.length,
        count: list.length,
      );
    }
    return out;
  }
}
