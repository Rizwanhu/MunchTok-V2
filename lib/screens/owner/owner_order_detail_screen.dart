import 'package:flutter/material.dart';

import '../../models/order.dart';
import '../../models/order_item.dart';
import '../../services/order_items_service.dart';
import '../../services/orders_service.dart';

class OwnerOrderDetailScreen extends StatelessWidget {
  const OwnerOrderDetailScreen({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final canCancel = OrdersService.instance.canCancel(order.status);
    final next = OrdersService.instance.nextStatus(order.status);
    return Scaffold(
      appBar: AppBar(title: Text('Order ${_shortId(order.id)}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _StatusProgress(status: order.status),
          const SizedBox(height: 12),
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Status: ${order.status}'),
                const SizedBox(height: 6),
                Text('Total: Rs ${order.totalAmount}'),
                const SizedBox(height: 6),
                if (order.dropoffLat != null && order.dropoffLng != null)
                  Text('Dropoff: ${order.dropoffLat}, ${order.dropoffLng}'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text('Items', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          FutureBuilder<List<OrderItem>>(
            future: OrderItemsService.instance.fetchForOrder(order.id),
            builder: (context, snap) {
              if (!snap.hasData) {
                return const _Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                );
              }
              final items = snap.data ?? const [];
              if (items.isEmpty) {
                return const _Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No items found for this order'),
                  ),
                );
              }
              return _Card(
                child: Column(
                  children: items
                      .map(
                        (it) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(it.dishName ?? 'Dish ${_shortId(it.dishId)}'),
                              ),
                              Text('x${it.quantity}'),
                              const SizedBox(width: 12),
                              Text('Rs ${it.priceAtTime}'),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: next == null
                  ? null
                  : () async {
                      await OrdersService.instance.advanceOrder(
                        orderId: order.id,
                        currentStatus: order.status,
                      );
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Advanced to $next')),
                      );
                      Navigator.of(context).pop();
                    },
              child: Text(next == null ? 'Completed' : 'Advance to $next'),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton(
              onPressed: !canCancel
                  ? null
                  : () async {
                      await OrdersService.instance.cancelOrder(
                        orderId: order.id,
                        currentStatus: order.status,
                      );
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Order cancelled')),
                      );
                      Navigator.of(context).pop();
                    },
              child: const Text('Cancel order'),
            ),
          ),
        ],
      ),
    );
  }
}

String _shortId(String id) => id.length <= 6 ? id : id.substring(id.length - 6);

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(12),
      child: Padding(padding: const EdgeInsets.all(12), child: child),
    );
  }
}

class _StatusProgress extends StatelessWidget {
  const _StatusProgress({required this.status});
  final String status;

  static const _flow = <String>[
    'pending',
    'confirmed',
    'preparing',
    'ready',
    'out_for_delivery',
    'delivered',
  ];

  @override
  Widget build(BuildContext context) {
    final idx = _flow.indexOf(status);
    return Row(
      children: List.generate(_flow.length, (i) {
        final active = i <= idx && idx >= 0;
        return Expanded(
          child: Container(
            height: 6,
            margin: EdgeInsets.only(right: i == _flow.length - 1 ? 0 : 6),
            decoration: BoxDecoration(
              color: active
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.outlineVariant,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        );
      }),
    );
  }
}

