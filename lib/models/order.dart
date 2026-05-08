class Order {
  const Order({
    required this.id,
    required this.customerId,
    required this.restaurantId,
    required this.status,
    required this.totalAmount,
    required this.createdAt,
    this.dropoffLat,
    this.dropoffLng,
  });

  final String id;
  final String customerId;
  final String restaurantId;
  final String status;
  final num totalAmount;
  final DateTime createdAt;
  final double? dropoffLat;
  final double? dropoffLng;

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: json['id'].toString(),
      customerId: json['customer_id'].toString(),
      restaurantId: json['restaurant_id'].toString(),
      status: (json['status'] ?? '').toString(),
      totalAmount: (json['total_amount'] as num?) ?? 0,
      dropoffLat: (json['dropoff_lat'] as num?)?.toDouble(),
      dropoffLng: (json['dropoff_lng'] as num?)?.toDouble(),
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

