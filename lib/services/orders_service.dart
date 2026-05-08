import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../bloc/cart_state.dart';

class OrdersService {
  OrdersService._();

  static final OrdersService instance = OrdersService._();

  SupabaseClient get _db => Supabase.instance.client;

  /// Creates a `pending` order + order_items and returns the new order id.
  Future<String> createOrderFromCart({
    required CartState cart,
    required String dropoffAddress,
    required double dropoffLat,
    required double dropoffLng,
    num deliveryFee = 150,
    num serviceFee = 30,
  }) async {
    final user = firebase_auth.FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('Not logged in');
    }
    final restaurantId = cart.restaurantId;
    if (restaurantId == null || cart.items.isEmpty) {
      throw StateError('Cart is empty');
    }

    final subtotal = cart.subtotal;
    final total = subtotal + deliveryFee + serviceFee;

    // Note: dropoffAddress is currently not part of the SRS schema columns.
    // We keep it client-side; only lat/lng are written to DB.
    final inserted = await _db
        .from('orders')
        .insert({
          'customer_id': user.uid,
          'restaurant_id': restaurantId,
          'status': 'pending',
          'total_amount': total,
          'dropoff_lat': dropoffLat,
          'dropoff_lng': dropoffLng,
        })
        .select('id')
        .single();

    final orderId = inserted['id'].toString();

    await _db.from('order_items').insert(
          cart.items
              .map(
                (item) => {
                  'order_id': orderId,
                  'dish_id': item.dish.id,
                  'quantity': item.quantity,
                  'price_at_time': item.dish.price,
                },
              )
              .toList(),
        );

    return orderId;
  }
}

