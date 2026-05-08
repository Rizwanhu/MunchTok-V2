import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/order_item.dart';

class OrderItemsService {
  OrderItemsService._();

  static final OrderItemsService instance = OrderItemsService._();

  SupabaseClient get _db => Supabase.instance.client;

  Future<List<OrderItem>> fetchForOrder(String orderId) async {
    final rows = await _db
        .from('order_items')
        .select('id, order_id, dish_id, quantity, price_at_time, dishes(name)')
        .eq('order_id', orderId);
    return (rows as List).map((e) => OrderItem.fromJson(e)).toList();
  }
}

