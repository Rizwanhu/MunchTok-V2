import 'package:supabase_flutter/supabase_flutter.dart';

import '../bloc/cart_state.dart';
import 'order_status_notifier_service.dart';
import 'users_service.dart';

class OrdersService {
  OrdersService._();

  static final OrdersService instance = OrdersService._();

  SupabaseClient get _db => Supabase.instance.client;

  static const _flow = <String>[
    'pending',
    'confirmed',
    'preparing',
    'ready',
    'out_for_delivery',
    'delivered',
  ];

  String? nextStatus(String current) {
    final i = _flow.indexOf(current);
    if (i < 0) return null;
    if (i == _flow.length - 1) return null;
    return _flow[i + 1];
  }

  bool canCancel(String current) {
    if (current == 'cancelled') return false;
    if (current == 'out_for_delivery' || current == 'delivered') return false;
    return true;
  }

  /// Creates a `pending` order + order_items and returns the new order id.
  Future<String> createOrderFromCart({
    required CartState cart,
    required String dropoffAddress,
    required double dropoffLat,
    required double dropoffLng,
    num deliveryFee = 150,
    num serviceFee = 30,
  }) async {
    final user = _db.auth.currentUser;
    if (user == null) {
      throw StateError('Not logged in');
    }

    await UsersService.instance.ensureCurrentUserProfile();

    final restaurantId = cart.restaurantId;
    if (restaurantId == null || cart.items.isEmpty) {
      throw StateError('Cart is empty');
    }

    final subtotal = cart.subtotal;
    final total = subtotal + deliveryFee + serviceFee;

    final payload = <String, dynamic>{
      'customer_id': user.id,
      'restaurant_id': restaurantId,
      'status': 'pending',
      'total_amount': total,
      'dropoff_lat': dropoffLat,
      'dropoff_lng': dropoffLng,
    };
    final address = dropoffAddress.trim();
    if (address.isNotEmpty) {
      payload['dropoff_address'] = address;
    }

    final inserted = await _db
        .from('orders')
        .insert(payload)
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

  /// Advances the order one step, only if the current status matches on DB.
  /// Returns true when the status was updated and a push was requested.
  Future<bool> advanceOrder({
    required String orderId,
    required String currentStatus,
  }) async {
    final next = nextStatus(currentStatus);
    if (next == null) return false;
    final updated = await _db
        .from('orders')
        .update({'status': next})
        .eq('id', orderId)
        .eq('status', currentStatus)
        .select('id, customer_id, status')
        .maybeSingle();

    if (updated == null) return false;

    await OrderStatusNotifierService.instance.notifyStatusChanged(
      orderId: updated['id'].toString(),
      customerId: updated['customer_id'].toString(),
      newStatus: updated['status'].toString(),
    );
    return true;
  }

  Future<bool> cancelOrder({
    required String orderId,
    required String currentStatus,
  }) async {
    if (!canCancel(currentStatus)) return false;
    final updated = await _db
        .from('orders')
        .update({'status': 'cancelled'})
        .eq('id', orderId)
        .eq('status', currentStatus)
        .select('id, customer_id, status')
        .maybeSingle();

    if (updated == null) return false;

    await OrderStatusNotifierService.instance.notifyStatusChanged(
      orderId: updated['id'].toString(),
      customerId: updated['customer_id'].toString(),
      newStatus: updated['status'].toString(),
    );
    return true;
  }
}

