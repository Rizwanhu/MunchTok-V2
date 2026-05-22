import 'dish.dart';
import '../services/reviews_service.dart';

class FeedReel {
  const FeedReel({
    required this.dish,
    required this.restaurantName,
    this.restaurantRating,
  });

  final Dish dish;
  final String restaurantName;
  final RestaurantRatingSummary? restaurantRating;

  factory FeedReel.fromSupabaseRow(
    Map<String, dynamic> row, {
    RestaurantRatingSummary? restaurantRating,
  }) {
    final restaurant = row['restaurants'];
    final restaurantName = restaurant is Map
        ? (restaurant['name'] ?? '').toString()
        : '';

    return FeedReel(
      dish: Dish.fromJson(row),
      restaurantName: restaurantName.isEmpty ? 'Restaurant' : restaurantName,
      restaurantRating: restaurantRating,
    );
  }
}

