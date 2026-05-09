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

  /// [CustomerFeedScreen] passes a `Map`; search uses a real [Dish].
  static Dish? tryFromNavArgs(dynamic args) {
    if (args is Dish) return args;
    if (args is Map) {
      final id = args['id']?.toString() ?? '';
      final restaurantId = args['restaurant_id']?.toString() ??
          args['restaurantId']?.toString() ??
          'mock-feed-restaurant';
      final name = (args['name'] ?? 'Dish').toString();
      final price = args['price'] is num ? args['price'] as num : num.tryParse('${args['price']}') ?? 0;
      final mediaUrl = (args['media_url'] ?? args['mediaUrl'] ?? '').toString();
      final description = args['description']?.toString();
      final dietaryFlags = (args['dietary_flags'] as List?)?.map((e) => e.toString()).toList() ??
          (args['dietaryFlags'] as List?)?.map((e) => e.toString()).toList() ??
          const <String>[];
      final cuisine = args['cuisine']?.toString();
      return Dish(
        id: id.isEmpty ? 'unknown' : id,
        restaurantId: restaurantId,
        name: name,
        price: price,
        mediaUrl: mediaUrl,
        description: description,
        dietaryFlags: dietaryFlags,
        cuisine: cuisine,
        popularityScore: (args['popularity_score'] as num?)?.round() ?? 0,
      );
    }
    return null;
  }
}

