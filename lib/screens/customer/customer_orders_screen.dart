import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/order.dart';
import '../../services/orders_query_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/munch_ui.dart';
import 'customer_order_detail_screen.dart';

class CustomerOrdersScreen extends StatelessWidget {
  const CustomerOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final customerId = user?.id;

    if (customerId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Orders')),
        body: const MunchEmptyState(
          icon: Icons.login_rounded,
          title: 'Sign in to view orders',
          subtitle: 'Your order history appears here after you log in.',
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const MunchScreenIntro(
            title: 'My orders',
            subtitle: 'Track delivery and leave reviews when delivered',
          ),
          Expanded(
            child: StreamBuilder<List<Order>>(
              stream: OrdersQueryService.instance.watchLatest(customerId: customerId),
              builder: (context, snap) {
                if (snap.hasError) {
                  return MunchEmptyState(
                    icon: Icons.error_outline_rounded,
                    title: 'Could not load orders',
                    subtitle: '${snap.error}',
                  );
                }

                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final orders = snap.data ?? const [];
                if (orders.isEmpty) {
                  return const MunchEmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'No orders yet',
                    subtitle: 'Place an order from the feed and it will show up here.',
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
                            builder: (_) => CustomerOrderDetailScreen(order: o),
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
      ),
    );
  }
}

String _shortId(String id) => id.length <= 6 ? id : id.substring(id.length - 6);
