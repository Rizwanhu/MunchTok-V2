import 'package:flutter/material.dart';

import '../../models/order.dart';

class OwnerOrderDetailScreen extends StatelessWidget {
  const OwnerOrderDetailScreen({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Order ${_shortId(order.id)}')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Status: ${order.status}'),
            const SizedBox(height: 8),
            Text('Total: Rs ${order.totalAmount}'),
            const SizedBox(height: 16),
            Text(
              'Items (TODO)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Next step: fetch order_items + show customer/address, then add Advance/Cancel actions (server enforced).',
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: null,
                child: const Text('Advance status (TODO)'),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                onPressed: null,
                child: const Text('Cancel order (TODO)'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _shortId(String id) => id.length <= 6 ? id : id.substring(id.length - 6);

