import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/order.dart';
import '../../models/order_item.dart';
import '../../services/order_items_service.dart';
import '../../services/orders_query_service.dart';
import '../../services/orders_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/order_review_section.dart';
import '../../widgets/order_route_map.dart';

class CustomerOrderDetailScreen extends StatelessWidget {
  const CustomerOrderDetailScreen({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Order?>(
      stream: OrdersQueryService.instance.watchOrder(order.id),
      initialData: order,
      builder: (context, snapshot) {
        final currentOrder = snapshot.data ?? order;

        final userId = Supabase.instance.client.auth.currentUser?.id;
        final isMine = userId != null && userId == currentOrder.customerId;
        final canCancel = isMine && OrdersService.instance.canCancel(currentOrder.status);
        final showRouteMap = currentOrder.status == 'out_for_delivery' &&
            currentOrder.dropoffLat != null &&
            currentOrder.dropoffLng != null;
        final showReview = currentOrder.status == 'delivered' && isMine;

        return Scaffold(
          appBar: AppBar(
            title: Text('Order ${_shortId(currentOrder.id)}'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Center(child: StatusBadge(status: currentOrder.status)),
              ),
            ],
          ),
          body: FutureBuilder<List<OrderItem>>(
            future: OrderItemsService.instance.fetchForOrder(currentOrder.id),
            builder: (context, itemsSnap) {
              final items = itemsSnap.data ?? const [];

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _StatusProgress(status: currentOrder.status),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Status: ${currentOrder.status.replaceAll('_', ' ')}'),
                          const SizedBox(height: 6),
                          Text('Total: Rs ${currentOrder.totalAmount}'),
                          if (currentOrder.dropoffAddress != null &&
                              currentOrder.dropoffAddress!.trim().isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text('Address: ${currentOrder.dropoffAddress}'),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (showRouteMap) ...[
                    const SizedBox(height: 12),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: OrderRouteMap(
                          restaurantId: currentOrder.restaurantId,
                          dropoffLat: currentOrder.dropoffLat!,
                          dropoffLng: currentOrder.dropoffLng!,
                          courierLat: currentOrder.courierLat,
                          courierLng: currentOrder.courierLng,
                        ),
                      ),
                    ),
                  ],
                  if (showReview) ...[
                    const SizedBox(height: 12),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: OrderReviewSection(
                          order: currentOrder,
                          items: items,
                          customerId: userId,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Text('Items', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  if (!itemsSnap.hasData)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    )
                  else if (items.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('No items found for this order'),
                      ),
                    )
                  else
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        child: Column(
                          children: items
                            .map(
                              (it) => Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        it.dishName ?? 'Dish ${_shortId(it.dishId)}',
                                      ),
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
                      ),
                    ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: !canCancel
                          ? null
                          : () async {
                              await OrdersService.instance.cancelOrder(
                                orderId: currentOrder.id,
                                currentStatus: currentOrder.status,
                              );
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Order cancelled')),
                              );
                              Navigator.of(context).pop();
                            },
                      icon: const Icon(Icons.cancel),
                      label: const Text('Cancel order'),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

String _shortId(String id) => id.length <= 6 ? id : id.substring(id.length - 6);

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
