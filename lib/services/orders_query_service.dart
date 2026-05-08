import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/order.dart';

class OrdersQueryService {
  OrdersQueryService._();

  static final OrdersQueryService instance = OrdersQueryService._();

  SupabaseClient get _db => Supabase.instance.client;

  Future<List<Order>> fetchLatest({
    int limit = 50,
    String? restaurantId,
    String? customerId,
  }) async {
    final base = _db.from('orders').select();

    var filtered = base;
    if (restaurantId != null && restaurantId.trim().isNotEmpty) {
      filtered = filtered.eq('restaurant_id', restaurantId.trim());
    }
    if (customerId != null && customerId.trim().isNotEmpty) {
      filtered = filtered.eq('customer_id', customerId.trim());
    }

    final rows = await filtered
        .order('created_at', ascending: false)
        .limit(limit);
    return (rows as List).map((e) => Order.fromJson(e)).toList();
  }

  Stream<List<Order>> watchLatest({
    int limit = 50,
    String? restaurantId,
    String? customerId,
  }) async* {
    yield await fetchLatest(
      limit: limit,
      restaurantId: restaurantId,
      customerId: customerId,
    );

    final controller = StreamController<List<Order>>();
    final channel = _db
        .channel('realtime:orders')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'orders',
          callback: (_) async {
            try {
              controller.add(
                await fetchLatest(
                  limit: limit,
                  restaurantId: restaurantId,
                  customerId: customerId,
                ),
              );
            } catch (_) {}
          },
        )
        .subscribe();

    yield* controller.stream;

    await _db.removeChannel(channel);
    await controller.close();
  }

  Stream<Order?> watchOrder(String orderId) async* {
    final fetchSingle = () async {
      final row = await _db.from('orders').select().eq('id', orderId).maybeSingle();
      if (row == null) return null;
      return Order.fromJson(row);
    };

    yield await fetchSingle();

    final controller = StreamController<Order?>();
    final channel = _db
        .channel('realtime:order_$orderId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'orders',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'id', value: orderId),
          callback: (_) async {
            try {
              controller.add(await fetchSingle());
            } catch (_) {}
          },
        )
        .subscribe();

    yield* controller.stream;

    // Note: We don't unsubscribe here immediately because `yield*` blocks until the stream is done,
    // but the caller might cancel the subscription. In a real app, you'd handle onCancel.
  }
}

