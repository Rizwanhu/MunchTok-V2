// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// // import 'package:video_player/video_player.dart';
//
// import '../../models/dish.dart';
// import '../../bloc/cart_cubit.dart';
// import '../../services/dishes_service.dart';
// import 'dish_detail_screen.dart';
//
// class CustomerFeedScreen extends StatefulWidget {
//   const CustomerFeedScreen({super.key});
//
//   @override
//   State<CustomerFeedScreen> createState() => _CustomerFeedScreenState();
// }
//
// class _CustomerFeedScreenState extends State<CustomerFeedScreen> {
//   final _pageController = PageController();
//
//   @override
//   void dispose() {
//     _pageController.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: StreamBuilder<List<Dish>>(
//         stream: DishesService.instance.watchLatest(),
//         builder: (context, snap) {
//           if (!snap.hasData) {
//             return const Center(child: CircularProgressIndicator());
//           }
//           final dishes = snap.data ?? const [];
//           if (dishes.isEmpty) {
//             return const Center(child: Text('No dishes yet'));
//           }
//
//           return PageView.builder(
//             controller: _pageController,
//             scrollDirection: Axis.vertical,
//             itemCount: dishes.length,
//             itemBuilder: (context, index) {
//               final dish = dishes[index];
//               return _FeedItem(dish: dish);
//             },
//           );
//         },
//       ),
//     );
//   }
// }
//
// class _FeedItem extends StatefulWidget {
//   const _FeedItem({required this.dish});
//
//   final Dish dish;
//
//   @override
//   State<_FeedItem> createState() => _FeedItemState();
// }
//
// class _FeedItemState extends State<_FeedItem> {
//   VideoPlayerController? _controller;
//   Future<void>? _init;
//
//   @override
//   void initState() {
//     super.initState();
//     final url = widget.dish.mediaUrl;
//     if (url.isNotEmpty) {
//       _controller = VideoPlayerController.networkUrl(Uri.parse(url));
//       _init = _controller!.initialize().then((_) {
//         _controller!
//           ..setLooping(true)
//           ..setVolume(1)
//           ..play();
//         if (mounted) setState(() {});
//       });
//     }
//   }
//
//   @override
//   void dispose() {
//     _controller?.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final dish = widget.dish;
//     return Stack(
//       fit: StackFit.expand,
//       children: [
//         if (_controller == null)
//           const ColoredBox(color: Colors.black)
//         else
//           FutureBuilder(
//             future: _init,
//             builder: (context, snap) {
//               if (snap.connectionState != ConnectionState.done) {
//                 return const ColoredBox(
//                   color: Colors.black,
//                   child: Center(child: CircularProgressIndicator()),
//                 );
//               }
//               return FittedBox(
//                 fit: BoxFit.cover,
//                 child: SizedBox(
//                   width: _controller!.value.size.width,
//                   height: _controller!.value.size.height,
//                   child: VideoPlayer(_controller!),
//                 ),
//               );
//             },
//           ),
//         Align(
//           alignment: Alignment.bottomLeft,
//           child: Padding(
//             padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
//             child: Column(
//               mainAxisSize: MainAxisSize.min,
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 InkWell(
//                   onTap: () {
//                     Navigator.of(context).push(
//                       MaterialPageRoute(
//                         builder: (_) => DishDetailScreen(dish: dish),
//                       ),
//                     );
//                   },
//                   child: Text(
//                     dish.name,
//                     style: Theme.of(context).textTheme.headlineSmall?.copyWith(
//                           color: Colors.white,
//                           fontWeight: FontWeight.w700,
//                         ),
//                   ),
//                 ),
//                 const SizedBox(height: 6),
//                 Text(
//                   'Rs ${dish.price}',
//                   style: Theme.of(context).textTheme.titleMedium?.copyWith(
//                         color: Colors.white70,
//                       ),
//                 ),
//                 const SizedBox(height: 12),
//                 SizedBox(
//                   height: 44,
//                   child: FilledButton(
//                     onPressed: () {
//                       final cart = context.read<CartCubit>();
//                       final ok = cart.tryAddDish(dish);
//                       if (ok) {
//                         ScaffoldMessenger.of(context).showSnackBar(
//                           const SnackBar(content: Text('Added to cart')),
//                         );
//                         return;
//                       }
//
//                       showModalBottomSheet(
//                         context: context,
//                         builder: (context) {
//                           return Padding(
//                             padding: const EdgeInsets.all(16),
//                             child: Column(
//                               mainAxisSize: MainAxisSize.min,
//                               crossAxisAlignment: CrossAxisAlignment.start,
//                               children: [
//                                 Text(
//                                   'Start a new cart?',
//                                   style: Theme.of(context).textTheme.titleLarge,
//                                 ),
//                                 const SizedBox(height: 8),
//                                 const Text(
//                                   'Your cart already has items from another restaurant. Clear it to add this item.',
//                                 ),
//                                 const SizedBox(height: 16),
//                                 Row(
//                                   children: [
//                                     Expanded(
//                                       child: OutlinedButton(
//                                         onPressed: () => Navigator.pop(context),
//                                         child: const Text('Cancel'),
//                                       ),
//                                     ),
//                                     const SizedBox(width: 12),
//                                     Expanded(
//                                       child: FilledButton(
//                                         onPressed: () {
//                                           context.read<CartCubit>().clearAndAdd(dish);
//                                           Navigator.pop(context);
//                                           ScaffoldMessenger.of(context).showSnackBar(
//                                             const SnackBar(content: Text('Cart cleared. Added item.')),
//                                           );
//                                         },
//                                         child: const Text('Clear & add'),
//                                       ),
//                                     ),
//                                   ],
//                                 ),
//                               ],
//                             ),
//                           );
//                         },
//                       );
//                     },
//                     child: const Text('Add to cart'),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ],
//     );
//   }
// }
//
