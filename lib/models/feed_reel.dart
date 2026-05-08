import 'dish.dart';

class FeedReel {
  const FeedReel({
    required this.dish,
    required this.restaurantName,
  });

  final Dish dish;
  final String restaurantName;

  factory FeedReel.fromSupabaseRow(Map<String, dynamic> row) {
    final restaurant = row['restaurants'];
    final restaurantName = restaurant is Map
        ? (restaurant['name'] ?? '').toString()
        : '';

    return FeedReel(
      dish: Dish.fromJson(row),
      restaurantName: restaurantName.isEmpty ? 'Restaurant' : restaurantName,
    );
  }
}

