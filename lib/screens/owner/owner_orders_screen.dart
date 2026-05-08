import 'package:flutter/material.dart';

import '../../models/order.dart';
import '../../services/app_prefs.dart';
import '../../services/orders_query_service.dart';
import 'owner_order_detail_screen.dart';

class OwnerOrdersScreen extends StatelessWidget {
  const OwnerOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      body: StreamBuilder<List<Order>>(
        stream: OrdersQueryService.instance.watchLatest(
          restaurantId: AppPrefs.ownerRestaurantId,
        ),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final orders = snap.data ?? const [];
          if (orders.isEmpty) {
            return const Center(
              child: Text('No incoming orders (check Restaurant ID in Profile)'),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              final o = orders[i];
              return Material(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => OwnerOrderDetailScreen(order: o),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Order ${_shortId(o.id)}',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text('Total: Rs ${o.totalAmount}'),
                            ],
                          ),
                        ),
                        _StatusChip(status: o.status),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

String _shortId(String id) => id.length <= 6 ? id : id.substring(id.length - 6);

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bg = switch (status) {
      'pending' => cs.secondaryContainer,
      'confirmed' => cs.primaryContainer,
      'preparing' => cs.tertiaryContainer,
      'ready' => cs.primaryContainer,
      'out_for_delivery' => cs.secondaryContainer,
      'delivered' => cs.primaryContainer,
      'cancelled' => cs.errorContainer,
      _ => cs.surfaceContainerHighest,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(status),
    );
  }
}

