import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/dish.dart';
import '../models/cart_item.dart';
import 'cart_state.dart';

class CartCubit extends Cubit<CartState> {
  CartCubit() : super(CartState.empty());

  /// Returns true if item was added, false if blocked (different restaurant).
  bool tryAddDish(Dish dish) {
    final restId = state.restaurantId;
    if (restId != null && restId != dish.restaurantId) return false;

    final items = [...state.items];
    final idx = items.indexWhere((e) => e.dish.id == dish.id);
    if (idx >= 0) {
      final existing = items[idx];
      items[idx] = existing.copyWith(quantity: existing.quantity + 1);
    } else {
      items.add(CartItem(dish: dish, quantity: 1));
    }

    emit(state.copyWith(items: items, restaurantId: dish.restaurantId));
    return true;
  }

  void clearAndAdd(Dish dish) {
    emit(CartState.empty());
    tryAddDish(dish);
  }

  void increment(String dishId) {
    final items = [...state.items];
    final idx = items.indexWhere((e) => e.dish.id == dishId);
    if (idx < 0) return;
    final existing = items[idx];
    items[idx] = existing.copyWith(quantity: existing.quantity + 1);
    emit(state.copyWith(items: items));
  }

  void decrement(String dishId) {
    final items = [...state.items];
    final idx = items.indexWhere((e) => e.dish.id == dishId);
    if (idx < 0) return;
    final existing = items[idx];
    final nextQty = existing.quantity - 1;
    if (nextQty <= 0) {
      items.removeAt(idx);
    } else {
      items[idx] = existing.copyWith(quantity: nextQty);
    }
    emit(state.copyWith(items: items, clearRestaurantId: items.isEmpty));
  }

  void clear() => emit(CartState.empty());
}

