import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:latlong2/latlong.dart';

import '../../bloc/cart_cubit.dart';
import '../../bloc/cart_state.dart';
import '../../services/location_service.dart';
import '../../services/orders_service.dart';
import '../../services/payment_service.dart';
import '../../widgets/osm_location_picker.dart';
import 'order_confirmation_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _address = TextEditingController();
  LatLng? _dropoff;
  bool _busy = false;

  static const _deliveryFee = 150;
  static const _serviceFee = 30;

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  Future<void> _initLocation() async {
    if (kIsWeb) return;
    final gps = await LocationService.instance.getCurrentLatLng();
    if (!mounted || gps == null) return;
    setState(() => _dropoff = gps);
  }

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _placeOrder(CartState cart) async {
    if (_address.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter delivery address label (e.g. home, street)')),
      );
      return;
    }

    final dropoff = _dropoff ?? (kIsWeb ? kDefaultMapCenter : null);
    if (dropoff == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tap the map to choose your precise delivery location.')),
      );
      return;
    }

    setState(() => _busy = true);
    try {
      final total = cart.subtotal + _deliveryFee + _serviceFee;

      if (kIsWeb) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Card payment runs on iOS/Android. Completing order without charge on web (demo).',
              ),
            ),
          );
        }
      } else {
        final pay = PaymentService.instance;
        final ready = await pay.initPaymentSheet(amountMajor: total);
        if (!ready) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Could not start payment. Check STRIPE_SECRET_KEY / STRIPE_PUBLISHABLE_KEY and currency in .env.',
              ),
            ),
          );
          setState(() => _busy = false);
          return;
        }

        final paid = await pay.presentPaymentSheet();
        if (!paid) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Payment was canceled or failed.')),
          );
          setState(() => _busy = false);
          return;
        }
      }

      final orderId = await OrdersService.instance.createOrderFromCart(
        cart: cart,
        dropoffAddress: _address.text.trim(),
        dropoffLat: dropoff.latitude,
        dropoffLng: dropoff.longitude,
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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to place order: $e')));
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
              Text(
                'Delivery location',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                'Tap the map for a precise drop-off point, or use My location.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              OsmLocationPicker(
                selected: _dropoff,
                initialCenter: _dropoff,
                onSelected: (p) => setState(() => _dropoff = p),
                onPlaceLabel: (label) {
                  if (_address.text.trim().isEmpty) {
                    _address.text = label.split(',').first.trim();
                  }
                },
                height: 240,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _address,
                decoration: const InputDecoration(
                  labelText: 'Address label',
                  hintText: 'e.g. Home — 12 Main St, Apt 4',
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
                    const _Row(
                      label: 'Delivery fee',
                      value: 'Rs $_deliveryFee',
                    ),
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
                  child:
                      _busy
                          ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                          : Text(kIsWeb ? 'Place order' : 'Pay & place order'),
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
      child: Padding(padding: const EdgeInsets.all(16), child: child),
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
    final style =
        bold
            ? Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)
            : Theme.of(context).textTheme.bodyMedium;
    return Row(
      children: [
        Expanded(child: Text(label, style: style)),
        Text(value, style: style),
      ],
    );
  }
}
