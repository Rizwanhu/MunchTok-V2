// import 'package:flutter/material.dart';
// import 'package:supabase_flutter/supabase_flutter.dart';
// // import 'package:flutter_map/flutter_map.dart';
// // import 'package:latlong2/latlong.dart';
//
// import '../../models/order.dart';
// import '../../models/order_item.dart';
// import '../../services/order_items_service.dart';
// import '../../services/orders_service.dart';
// import '../../services/orders_query_service.dart';
//
// class CustomerOrderDetailScreen extends StatelessWidget {
//   const CustomerOrderDetailScreen({super.key, required this.order});
//
//   final Order order;
//
//   @override
//   Widget build(BuildContext context) {
//     return StreamBuilder<Order?>(
//       stream: OrdersQueryService.instance.watchOrder(order.id),
//       initialData: order,
//       builder: (context, snapshot) {
//         final currentOrder = snapshot.data ?? order;
//
//         final userId = Supabase.instance.client.auth.currentUser?.id;
//         final isMine = userId != null && userId == currentOrder.customerId;
//         final canCancel = isMine && OrdersService.instance.canCancel(currentOrder.status);
//
//         return Scaffold(
//           appBar: AppBar(title: Text('Order ${_shortId(currentOrder.id)}')),
//           body: ListView(
//             padding: const EdgeInsets.all(16),
//             children: [
//               _StatusProgress(status: currentOrder.status),
//               const SizedBox(height: 12),
//               _Card(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text('Status: ${currentOrder.status.replaceAll('_', ' ')}'),
//                     const SizedBox(height: 6),
//                     Text('Total: Rs ${currentOrder.totalAmount}'),
//                     const SizedBox(height: 6),
//                     if (currentOrder.dropoffLat != null && currentOrder.dropoffLng != null)
//                       Text('Dropoff: ${currentOrder.dropoffLat}, ${currentOrder.dropoffLng}'),
//                   ],
//                 ),
//               ),
//               const SizedBox(height: 12),
//
//               // Map Integration
//               if (currentOrder.status == 'out_for_delivery' && currentOrder.dropoffLat != null && currentOrder.dropoffLng != null)
//                 _Card(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text('Live Tracking', style: Theme.of(context).textTheme.titleMedium),
//                       const SizedBox(height: 8),
//                       SizedBox(
//                         height: 250,
//                         child: ClipRRect(
//                           borderRadius: BorderRadius.circular(8),
//                           child: FlutterMap(
//                             options: MapOptions(
//                               initialCenter: LatLng(
//                                 currentOrder.courierLat ?? currentOrder.dropoffLat!,
//                                 currentOrder.courierLng ?? currentOrder.dropoffLng!,
//                               ),
//                               initialZoom: 15.0,
//                             ),
//                             children: [
//                               TileLayer(
//                                 urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
//                                 userAgentPackageName: 'com.example.app',
//                               ),
//                               MarkerLayer(
//                                 markers: [
//                                   // Dropoff Marker
//                                   Marker(
//                                     point: LatLng(currentOrder.dropoffLat!, currentOrder.dropoffLng!),
//                                     width: 40,
//                                     height: 40,
//                                     child: const Icon(Icons.location_on, color: Colors.red, size: 40),
//                                   ),
//                                   // Courier Marker
//                                   if (currentOrder.courierLat != null && currentOrder.courierLng != null)
//                                     Marker(
//                                       point: LatLng(currentOrder.courierLat!, currentOrder.courierLng!),
//                                       width: 40,
//                                       height: 40,
//                                       child: const Icon(Icons.delivery_dining, color: Colors.blue, size: 40),
//                                     ),
//                                 ],
//                               ),
//                             ],
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               if (currentOrder.status == 'out_for_delivery') const SizedBox(height: 12),
//
//               Text('Items', style: Theme.of(context).textTheme.titleMedium),
//               const SizedBox(height: 8),
//               FutureBuilder<List<OrderItem>>(
//                 future: OrderItemsService.instance.fetchForOrder(currentOrder.id),
//                 builder: (context, snap) {
//                   if (!snap.hasData) {
//                     return const _Card(
//                       child: Padding(
//                         padding: EdgeInsets.all(16),
//                         child: Center(child: CircularProgressIndicator()),
//                       ),
//                     );
//                   }
//                   final items = snap.data ?? const [];
//                   if (items.isEmpty) {
//                     return const _Card(
//                       child: Padding(
//                         padding: EdgeInsets.all(16),
//                         child: Text('No items found for this order'),
//                       ),
//                     );
//                   }
//                   return _Card(
//                     child: Column(
//                       children: items
//                           .map(
//                             (it) => Padding(
//                               padding: const EdgeInsets.symmetric(vertical: 8),
//                               child: Row(
//                                 children: [
//                                   Expanded(
//                                     child: Text(
//                                       it.dishName ?? 'Dish ${_shortId(it.dishId)}',
//                                     ),
//                                   ),
//                                   Text('x${it.quantity}'),
//                                   const SizedBox(width: 12),
//                                   Text('Rs ${it.priceAtTime}'),
//                                 ],
//                               ),
//                             ),
//                           )
//                           .toList(),
//                     ),
//                   );
//                 },
//               ),
//               const SizedBox(height: 16),
//               SizedBox(
//                 width: double.infinity,
//                 height: 48,
//                 child: OutlinedButton.icon(
//                   onPressed: !canCancel
//                       ? null
//                       : () async {
//                           await OrdersService.instance.cancelOrder(
//                             orderId: currentOrder.id,
//                             currentStatus: currentOrder.status,
//                           );
//                           if (!context.mounted) return;
//                           ScaffoldMessenger.of(context).showSnackBar(
//                             const SnackBar(content: Text('Order cancelled')),
//                           );
//                           Navigator.of(context).pop();
//                         },
//                   icon: const Icon(Icons.cancel),
//                   label: const Text('Cancel order'),
//                 ),
//               ),
//             ],
//           ),
//         );
//       }
//     );
//   }
// }
//
// String _shortId(String id) => id.length <= 6 ? id : id.substring(id.length - 6);
//
// class _Card extends StatelessWidget {
//   const _Card({required this.child});
//   final Widget child;
//
//   @override
//   Widget build(BuildContext context) {
//     return Material(
//       color: Theme.of(context).colorScheme.surfaceContainerHighest,
//       borderRadius: BorderRadius.circular(12),
//       child: Padding(padding: const EdgeInsets.all(12), child: child),
//     );
//   }
// }
//
// class _StatusProgress extends StatelessWidget {
//   const _StatusProgress({required this.status});
//   final String status;
//
//   static const _flow = <String>[
//     'pending',
//     'confirmed',
//     'preparing',
//     'ready',
//     'out_for_delivery',
//     'delivered',
//   ];
//
//   @override
//   Widget build(BuildContext context) {
//     final idx = _flow.indexOf(status);
//     return Row(
//       children: List.generate(_flow.length, (i) {
//         final active = i <= idx && idx >= 0;
//         return Expanded(
//           child: Container(
//             height: 6,
//             margin: EdgeInsets.only(right: i == _flow.length - 1 ? 0 : 6),
//             decoration: BoxDecoration(
//               color: active
//                   ? Theme.of(context).colorScheme.primary
//                   : Theme.of(context).colorScheme.outlineVariant,
//               borderRadius: BorderRadius.circular(999),
//             ),
//           ),
//         );
//       }),
//     );
//   }
// }
//
