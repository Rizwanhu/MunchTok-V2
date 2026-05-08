class OrderItem {
  const OrderItem({
    required this.id,
    required this.orderId,
    required this.dishId,
    required this.quantity,
    required this.priceAtTime,
    this.dishName,
  });

  final String id;
  final String orderId;
  final String dishId;
  final int quantity;
  final num priceAtTime;
  final String? dishName;

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    final dish = json['dishes'];
    return OrderItem(
      id: json['id'].toString(),
      orderId: json['order_id'].toString(),
      dishId: json['dish_id'].toString(),
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      priceAtTime: (json['price_at_time'] as num?) ?? 0,
      dishName: dish is Map ? dish['name']?.toString() : null,
    );
  }
}

