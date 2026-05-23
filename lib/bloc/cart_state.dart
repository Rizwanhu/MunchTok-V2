import '../models/cart_item.dart';

class CartState {
  const CartState({
    required this.items,
    required this.restaurantId,
  });

  final List<CartItem> items;
  final String? restaurantId;

  num get subtotal => items.fold<num>(
        0,
        (sum, item) => sum + (item.dish.price * item.quantity),
      );

  /// Highest per-dish delivery fee in the cart (one delivery charge per order).
  num get deliveryFee {
    if (items.isEmpty) return 0;
    return items
        .map((e) => e.dish.deliveryFee)
        .fold<num>(0, (max, fee) => fee > max ? fee : max);
  }

  num get total => subtotal + deliveryFee;

  int get totalQuantity =>
      items.fold<int>(0, (sum, item) => sum + item.quantity);

  int quantityForDish(String dishId) {
    final item = items.where((e) => e.dish.id == dishId).cast<CartItem?>().firstWhere(
          (e) => e != null,
          orElse: () => null,
        );
    return item?.quantity ?? 0;
  }

  CartState copyWith({
    List<CartItem>? items,
    String? restaurantId,
    bool clearRestaurantId = false,
  }) {
    return CartState(
      items: items ?? this.items,
      restaurantId: clearRestaurantId ? null : (restaurantId ?? this.restaurantId),
    );
  }

  factory CartState.empty() => const CartState(items: [], restaurantId: null);
}

