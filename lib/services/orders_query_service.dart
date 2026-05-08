import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/order.dart';

class OrdersQueryService {
  OrdersQueryService._();

  static final OrdersQueryService instance = OrdersQueryService._();

  SupabaseClient get _db => Supabase.instance.client;

  Future<List<Order>> fetchLatest({int limit = 50}) async {
    final rows = await _db
        .from('orders')
        .select()
        .order('created_at', ascending: false)
        .limit(limit);
    return (rows as List).map((e) => Order.fromJson(e)).toList();
  }

  Stream<List<Order>> watchLatest({int limit = 50}) async* {
    yield await fetchLatest(limit: limit);

    final controller = StreamController<List<Order>>();
    final channel = _db
        .channel('realtime:orders')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'orders',
          callback: (_) async {
            try {
              controller.add(await fetchLatest(limit: limit));
            } catch (_) {}
          },
        )
        .subscribe();

    yield* controller.stream;

    await _db.removeChannel(channel);
    await controller.close();
  }
}

