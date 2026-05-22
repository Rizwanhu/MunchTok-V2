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
  });

  final String id;
  final String orderId;
  final int rating;
  final String? comment;

  factory ReviewRecord.fromJson(Map<String, dynamic> json) {
    return ReviewRecord(
      id: json['id'].toString(),
      orderId: json['order_id'].toString(),
      rating: (json['rating'] as num?)?.toInt() ?? 0,
      comment: json['comment']?.toString(),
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
        .select('id, order_id, rating, comment')
        .eq('order_id', orderId)
        .eq('customer_id', customerId)
        .maybeSingle();
    if (row == null) return null;
    return ReviewRecord.fromJson(row);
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
