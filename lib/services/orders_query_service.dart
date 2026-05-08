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
  }) async {
    final base = _db.from('orders').select();
    final filtered = (restaurantId != null && restaurantId.trim().isNotEmpty)
        ? base.eq('restaurant_id', restaurantId.trim())
        : base;
    final rows = await filtered
        .order('created_at', ascending: false)
        .limit(limit);
    return (rows as List).map((e) => Order.fromJson(e)).toList();
  }

  Stream<List<Order>> watchLatest({
    int limit = 50,
    String? restaurantId,
  }) async* {
    yield await fetchLatest(limit: limit, restaurantId: restaurantId);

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
                await fetchLatest(limit: limit, restaurantId: restaurantId),
              );
            } catch (_) {}
          },
        )
        .subscribe();

    yield* controller.stream;

    await _db.removeChannel(channel);
    await controller.close();
  }
}

