import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/cart_cubit.dart';
import '../../bloc/cart_state.dart';
import '../../services/orders_service.dart';
import '../../services/payment_service.dart';
import 'order_confirmation_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _address = TextEditingController();
  bool _busy = false;

  static const _deliveryFee = 150;
  static const _serviceFee = 30;

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _placeOrder(CartState cart) async {
    if (_address.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter delivery address')),
      );
      return;
    }

    setState(() => _busy = true);
    try {
      final total = cart.subtotal + _deliveryFee + _serviceFee;

      // 1. Initialize Stripe Payment Sheet
      // final paymentService;
      // final isReady = await paymentService.initPaymentSheet(total);

      // if () {
      //   if (!mounted) return;
      //   ScaffoldMessenger.of(context).showSnackBar(
      //     const SnackBar(content: Text('Could not initialize payment. Ensure Stripe Edge Function is deployed.')),
      //   );
      //   setState(() => _busy = false);
      //   return;
      // }

      // 2. Present Payment Sheet
      // final paymentSuccess = await paymentService.presentPaymentSheet();
      
      // if (!paymentSuccess) {
      //   if (!mounted) return;
      //   ScaffoldMessenger.of(context).showSnackBar(
      //     const SnackBar(content: Text('Payment failed or was canceled.')),
      //   );
      //   setState(() => _busy = false);
      //   return;
      // }

      // 3. If payment is successful, create the order in Supabase
      // Demo defaults (until location flow is implemented)
      const demoLat = 31.5204; // Lahore
      const demoLng = 74.3587;

      final orderId = await OrdersService.instance.createOrderFromCart(
        cart: cart,
        dropoffAddress: _address.text.trim(),
        dropoffLat: demoLat,
        dropoffLng: demoLng,
        deliveryFee: _deliveryFee,
        serviceFee: _serviceFee,
      );

      if (!mounted) return;
      context.read<CartCubit>().clear();

      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => OrderConfirmationScreen(orderId: orderId),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to place order: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CartCubit, CartState>(
      builder: (context, cart) {
        if (cart.items.isEmpty) {
          return const Scaffold(
            body: Center(child: Text('Your cart is empty')),
          );
        }

        final subtotal = cart.subtotal;
        final total = subtotal + _deliveryFee + _serviceFee;

        return Scaffold(
          appBar: AppBar(title: const Text('Checkout')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextField(
                controller: _address,
                decoration: const InputDecoration(
                  labelText: 'Delivery address',
                  border: OutlineInputBorder(),
                ),
                minLines: 2,
                maxLines: 3,
                textInputAction: TextInputAction.done,
              ),
              const SizedBox(height: 16),
              _Card(
                child: Column(
                  children: [
                    _Row(label: 'Subtotal', value: 'Rs $subtotal'),
                    const SizedBox(height: 8),
                    const _Row(label: 'Delivery fee', value: 'Rs $_deliveryFee'),
                    const SizedBox(height: 8),
                    const _Row(label: 'Service fee', value: 'Rs $_serviceFee'),
                    const Divider(height: 24),
                    _Row(label: 'Total', value: 'Rs $total', bold: true),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: _busy ? null : () => _placeOrder(cart),
                  child: _busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Place order'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: child,
      ),
    );
  }
}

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

