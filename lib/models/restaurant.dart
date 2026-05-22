class Restaurant {
  const Restaurant({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.lat,
    required this.lng,
  });

  final String id;
  final String ownerId;
  final String name;
  final double lat;
  final double lng;

  bool get hasValidLocation => lat != 0 || lng != 0;

  factory Restaurant.fromJson(Map<String, dynamic> json) {
    return Restaurant(
      id: json['id'].toString(),
      ownerId: json['owner_id'].toString(),
      name: (json['name'] ?? '').toString(),
      lat: (json['lat'] as num?)?.toDouble() ?? 0,
      lng: (json['lng'] as num?)?.toDouble() ?? 0,
    );
  }
}
