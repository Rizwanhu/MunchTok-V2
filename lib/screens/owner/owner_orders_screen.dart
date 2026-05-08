import 'package:flutter/material.dart';
import '../../models/order.dart';
import '../../services/orders_query_service.dart';
import '../../services/owner_menu_service.dart';
import 'owner_order_detail_screen.dart';

class OwnerOrdersScreen extends StatelessWidget {
  const OwnerOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Orders'),
      ),
      body: FutureBuilder<List<String>>(
        future: OwnerMenuService.instance.fetchMyRestaurantIds(),
        builder: (context, restaurantsSnap) {
          if (restaurantsSnap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          final restaurantIds = restaurantsSnap.data ?? const [];
          if (restaurantIds.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.storefront_outlined,
                      size: 56,
                      color: Theme.of(context).colorScheme.outline,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No restaurant found',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'This owner account is not linked to any restaurant in the database.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          // Use the first restaurant for the existing orders query.
          // (Can be extended later to show a multi-restaurant picker.)
          final restaurantId = restaurantIds.first;

          return StreamBuilder<List<Order>>(
            stream: OrdersQueryService.instance.watchLatest(
              restaurantId: restaurantId,
            ),
            builder: (context, snap) {
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final orders = snap.data ?? const [];
              if (orders.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.inbox_outlined,
                          size: 56,
                          color: Theme.of(context).colorScheme.outline,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No incoming orders',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Restaurant: ${_shortId(restaurantId)}',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: orders.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, i) {
                  final o = orders[i];
                  return Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => OwnerOrderDetailScreen(order: o),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .secondaryContainer,
                              foregroundColor:
                                  Theme.of(context).colorScheme.onSecondaryContainer,
                              child: const Icon(Icons.receipt_long),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Order ${_shortId(o.id)}',
                                    style: Theme.of(context).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Total: Rs ${o.totalAmount}',
                                    style: Theme.of(context).textTheme.bodyMedium,
                                  ),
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
    final (bg, fg, icon) = switch (status) {
      'pending' => (cs.secondaryContainer, cs.onSecondaryContainer, Icons.schedule),
      'confirmed' => (cs.primaryContainer, cs.onPrimaryContainer, Icons.check_circle),
      'preparing' => (cs.tertiaryContainer, cs.onTertiaryContainer, Icons.soup_kitchen),
      'ready' => (cs.primaryContainer, cs.onPrimaryContainer, Icons.restaurant),
      'out_for_delivery' => (cs.secondaryContainer, cs.onSecondaryContainer, Icons.delivery_dining),
      'delivered' => (cs.primaryContainer, cs.onPrimaryContainer, Icons.done_all),
      'cancelled' => (cs.errorContainer, cs.onErrorContainer, Icons.cancel),
      _ => (cs.surfaceContainerHighest, cs.onSurface, Icons.info_outline),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 6),
          Text(
            status.replaceAll('_', ' '),
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(color: fg, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

