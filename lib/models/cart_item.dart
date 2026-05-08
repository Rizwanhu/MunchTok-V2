import 'dish.dart';

class CartItem {
  const CartItem({required this.dish, required this.quantity});

  final Dish dish;
  final int quantity;

  CartItem copyWith({int? quantity}) =>
      CartItem(dish: dish, quantity: quantity ?? this.quantity);
}

