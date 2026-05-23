import 'package:flutter/material.dart';

import '../../models/order.dart';
import '../../models/order_item.dart';
import '../../services/order_items_service.dart';
import '../../services/orders_query_service.dart';
import '../../services/orders_service.dart';
import '../../services/reviews_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/order_route_map.dart';
import '../../widgets/review_display.dart';

class OwnerOrderDetailScreen extends StatefulWidget {
  const OwnerOrderDetailScreen({super.key, required this.order});

  final Order order;

  @override
  State<OwnerOrderDetailScreen> createState() => _OwnerOrderDetailScreenState();
}

class _OwnerOrderDetailScreenState extends State<OwnerOrderDetailScreen> {
  bool _busy = false;

  Future<void> _advance(Order current) async {
    final next = OrdersService.instance.nextStatus(current.status);
    if (next == null || _busy) return;

    setState(() => _busy = true);
    try {
      final ok = await OrdersService.instance.advanceOrder(
        orderId: current.id,
        currentStatus: current.status,
      );
      if (!mounted) return;
      if (ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Advanced to $next')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not advance — status may have changed. Try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancel(Order current) async {
    if (_busy) return;

    setState(() => _busy = true);
    try {
      final ok = await OrdersService.instance.cancelOrder(
        orderId: current.id,
        currentStatus: current.status,
      );
      if (!mounted) return;
      if (ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Order cancelled')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not cancel — status may have changed.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Order?>(
      stream: OrdersQueryService.instance.watchOrder(widget.order.id),
      initialData: widget.order,
      builder: (context, snap) {
        final order = snap.data ?? widget.order;
        final canCancel = OrdersService.instance.canCancel(order.status);
        final next = OrdersService.instance.nextStatus(order.status);
        final showRouteMap = order.status == 'out_for_delivery' &&
            order.dropoffLat != null &&
            order.dropoffLng != null;
        final showCustomerReview = order.status == 'delivered';

        return Scaffold(
          appBar: AppBar(
            title: Text('Order ${_shortId(order.id)}'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Center(child: StatusBadge(status: order.status)),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _StatusProgress(status: order.status),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Status: ${order.status.replaceAll('_', ' ')}'),
                      const SizedBox(height: 6),
                      Text('Total: Rs ${order.totalAmount}'),
                      const SizedBox(height: 6),
                      if (order.dropoffAddress != null &&
                          order.dropoffAddress!.trim().isNotEmpty)
                        Text('Address: ${order.dropoffAddress}'),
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
                      restaurantId: order.restaurantId,
                      dropoffLat: order.dropoffLat!,
                      dropoffLng: order.dropoffLng!,
                      courierLat: order.courierLat,
                      courierLng: order.courierLng,
                    ),
                  ),
                ),
              ],
              if (showCustomerReview) ...[
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: FutureBuilder<ReviewRecord?>(
                      future: ReviewsService.instance.fetchReviewForOrderId(order.id),
                      builder: (context, reviewSnap) {
                        if (!reviewSnap.hasData) {
                          return const Padding(
                            padding: EdgeInsets.all(12),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        final review = reviewSnap.data;
                        if (review == null) {
                          return Text(
                            'No customer review yet for this order.',
                            style: Theme.of(context).textTheme.bodySmall,
                          );
                        }
                        return OrderReviewDisplay(
                          review: review,
                          title: 'Customer review',
                        );
                      },
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Text('Items', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              FutureBuilder<List<OrderItem>>(
                future: OrderItemsService.instance.fetchForOrder(order.id),
                builder: (context, itemsSnap) {
                  if (!itemsSnap.hasData) {
                    return const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    );
                  }
                  final items = itemsSnap.data ?? const [];
                  if (items.isEmpty) {
                    return const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('No items found for this order'),
                      ),
                    );
                  }
                  return Card(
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
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              GradientButton(
                label: next == null ? 'Completed' : 'Advance to $next',
                icon: Icons.arrow_forward_rounded,
                isLoading: _busy,
                onTap: next == null || _busy ? null : () => _advance(order),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  onPressed: !canCancel || _busy ? null : () => _cancel(order),
                  child: const Text('Cancel order'),
                ),
              ),
            ],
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
