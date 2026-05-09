class Dish {
  const Dish({
    required this.id,
    required this.restaurantId,
    required this.name,
    required this.price,
    required this.mediaUrl,
    this.description,
    this.dietaryFlags = const [],
    this.cuisine,
    this.popularityScore = 0,
  });

  final String id;
  final String restaurantId;
  final String name;
  final num price;
  final String mediaUrl;
  final String? description;
  final List<String> dietaryFlags;
  final String? cuisine;
  final int popularityScore;

  factory Dish.fromJson(Map<String, dynamic> json) {
    return Dish(
      id: json['id'].toString(),
      restaurantId: json['restaurant_id'].toString(),
      name: (json['name'] ?? '').toString(),
      description: json['description']?.toString(),
      price: (json['price'] as num?) ?? 0,
      mediaUrl: (json['media_url'] ?? '').toString(),
      dietaryFlags: (json['dietary_flags'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      cuisine: json['cuisine']?.toString(),
      popularityScore: (json['popularity_score'] as num?)?.round() ?? 0,
    );
  }
}

