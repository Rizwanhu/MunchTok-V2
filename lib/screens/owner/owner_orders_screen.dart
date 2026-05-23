import 'package:flutter/material.dart';
import '../../models/order.dart';
import '../../services/orders_query_service.dart';
import '../../services/owner_menu_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/munch_ui.dart';
import 'owner_order_detail_screen.dart';

class OwnerOrdersScreen extends StatelessWidget {
  const OwnerOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      body: FutureBuilder<String?>(
        future: OwnerMenuService.instance.ensureMyRestaurantExists(),
        builder: (context, restaurantsSnap) {
          if (restaurantsSnap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          final restaurantId = restaurantsSnap.data?.trim();
          if (restaurantId == null || restaurantId.isEmpty) {
            return const MunchEmptyState(
              icon: Icons.storefront_outlined,
              title: 'No restaurant found',
              subtitle:
                  'Set up your restaurant from the Menu tab, then orders will appear here.',
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const MunchScreenIntro(
                title: 'Incoming orders',
                subtitle: 'Tap an order to advance status or view details',
              ),
              Expanded(
                child: StreamBuilder<List<Order>>(
            stream: OrdersQueryService.instance.watchLatest(
              restaurantId: restaurantId,
            ),
            builder: (context, snap) {
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final orders = snap.data ?? const [];
              if (orders.isEmpty) {
                return const MunchEmptyState(
                  icon: Icons.inbox_outlined,
                  title: 'No incoming orders',
                  subtitle: 'New customer orders will show up here in real time.',
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                itemCount: orders.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  final o = orders[i];
                  return MunchListCard(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => OwnerOrderDetailScreen(order: o),
                        ),
                      );
                    },
                    leading: const MunchAccentAvatar(icon: Icons.receipt_long),
                    title: 'Order ${_shortId(o.id)}',
                    subtitle: Text('Total Rs ${o.totalAmount}'),
                    trailing: StatusBadge(status: o.status),
                  );
                },
              );
            },
          ),
              ),
            ],
          );
        },
      ),
    );
  }
}

String _shortId(String id) => id.length <= 6 ? id : id.substring(id.length - 6);

