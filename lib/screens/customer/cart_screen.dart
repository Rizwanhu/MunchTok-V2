import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../bloc/cart_cubit.dart';
import '../../bloc/cart_state.dart';
import '../../models/order.dart';
import '../../services/orders_query_service.dart';
import 'checkout_screen.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final customerId = Supabase.instance.client.auth.currentUser?.id;

    return BlocBuilder<CartCubit, CartState>(
      builder: (context, state) {
        if (state.items.isEmpty) {
          return const Scaffold(
            body: Center(child: Text('Your cart is empty')),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('Cart'),
            actions: [
              IconButton(
                onPressed: () => context.read<CartCubit>().clear(),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
          body: Column(
            children: [
              if (customerId != null) _ActiveOrderBanner(customerId: customerId),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: state.items.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, i) {
                    if (i == state.items.length) {
                      return _TotalsCard(
                        subtotal: state.subtotal,
                        isLoggedIn: customerId != null,
                      );
                    }

                    final item = state.items[i];
                    return Material(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.dish.name,
                                    style: Theme.of(context).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 4),
                                  Text('Rs ${item.dish.price}'),
                                ],
                              ),
                            ),
                            _QtyStepper(
                              quantity: item.quantity,
                              onMinus: () => context.read<CartCubit>().decrement(item.dish.id),
                              onPlus: () => context.read<CartCubit>().increment(item.dish.id),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _QtyStepper extends StatelessWidget {
  const _QtyStepper({
    required this.quantity,
    required this.onMinus,
    required this.onPlus,
  });

  final int quantity;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(onPressed: onMinus, icon: const Icon(Icons.remove_circle_outline)),
        Text('$quantity', style: Theme.of(context).textTheme.titleMedium),
        IconButton(onPressed: onPlus, icon: const Icon(Icons.add_circle_outline)),
      ],
    );
  }
}

class _TotalsCard extends StatelessWidget {
  const _TotalsCard({
    required this.subtotal,
    required this.isLoggedIn,
  });

  final num subtotal;
  final bool isLoggedIn;

  @override
  Widget build(BuildContext context) {
    // TODO: replace with real values & checkout screen per SRS
    final deliveryFee = 150;
    final serviceFee = 30;
    final total = subtotal + deliveryFee + serviceFee;

    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _Row(label: 'Subtotal', value: 'Rs $subtotal'),
            const SizedBox(height: 8),
            _Row(label: 'Delivery fee', value: 'Rs $deliveryFee'),
            const SizedBox(height: 8),
            _Row(label: 'Service fee', value: 'Rs $serviceFee'),
            const Divider(height: 24),
            _Row(label: 'Total', value: 'Rs $total', bold: true),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: () {
                  if (!isLoggedIn) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please log in to continue checkout')),
                    );
                    return;
                  }
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CheckoutScreen()),
                  );
                },
                child: const Text('Checkout'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActiveOrderBanner extends StatelessWidget {
  const _ActiveOrderBanner({required this.customerId});

  final String customerId;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Order>>(
      stream: OrdersQueryService.instance.watchLatest(customerId: customerId, limit: 1),
      builder: (context, snap) {
        final orders = snap.data ?? const <Order>[];
        if (orders.isEmpty) return const SizedBox.shrink();

        final latest = orders.first;
        if (latest.status == 'delivered' || latest.status == 'cancelled') {
          return const SizedBox.shrink();
        }

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.secondaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            'Latest order ${_shortId(latest.id)} is ${latest.status.replaceAll('_', ' ')}',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSecondaryContainer,
                  fontWeight: FontWeight.w600,
                ),
          ),
        );
      },
    );
  }
}

String _shortId(String id) => id.length <= 6 ? id : id.substring(id.length - 6);

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, this.bold = false});

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = bold
        ? Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)
        : Theme.of(context).textTheme.bodyMedium;
    return Row(
      children: [
        Expanded(child: Text(label, style: style)),
        Text(value, style: style),
      ],
    );
  }
}

