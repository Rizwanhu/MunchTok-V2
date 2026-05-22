import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class OrderStatusNotifierService {
  OrderStatusNotifierService._();

  static final OrderStatusNotifierService instance = OrderStatusNotifierService._();

  SupabaseClient get _db => Supabase.instance.client;

  Future<void> notifyStatusChanged({
    required String orderId,
    required String customerId,
    required String newStatus,
  }) async {
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final response = await _db.functions.invoke(
          'order-status-notifier',
          body: {
            'order_id': orderId,
            'customer_id': customerId,
            'new_status': newStatus,
          },
        );

        final status = response.status;
        if (status >= 200 && status < 300) {
          debugPrint('Order status push sent ($newStatus) for $orderId');
          return;
        }

        debugPrint(
          'Order status push failed (HTTP $status) for $orderId -> $newStatus: ${response.data}',
        );
      } catch (e) {
        debugPrint('Order status push error for $orderId -> $newStatus: $e');
      }

      if (attempt == 0) {
        await Future<void>.delayed(const Duration(milliseconds: 400));
      }
    }
  }
}
