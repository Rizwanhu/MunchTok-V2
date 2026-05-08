// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// // import 'package:video_player/video_player.dart';
//
// import '../../bloc/cart_cubit.dart';
// import '../../models/dish.dart';
//
// class DishDetailScreen extends StatefulWidget {
//   const DishDetailScreen({super.key, required this.dish});
//
//   final Dish dish;
//
//   @override
//   State<DishDetailScreen> createState() => _DishDetailScreenState();
// }
//
// class _DishDetailScreenState extends State<DishDetailScreen> {
//   // VideoPlayerController? _controller;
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
//     return Scaffold(
//       appBar: AppBar(title: Text(dish.name)),
//       body: ListView(
//         children: [
//           AspectRatio(
//             aspectRatio: 9 / 16,
//             child: _controller == null
//                 ? const ColoredBox(color: Colors.black)
//                 : FutureBuilder(
//                     future: _init,
//                     builder: (context, snap) {
//                       if (snap.connectionState != ConnectionState.done) {
//                         return const ColoredBox(
//                           color: Colors.black,
//                           child: Center(child: CircularProgressIndicator()),
//                         );
//                       }
//                       return FittedBox(
//                         fit: BoxFit.cover,
//                         child: SizedBox(
//                           width: _controller!.value.size.width,
//                           height: _controller!.value.size.height,
//                           child: VideoPlayer(_controller!),
//                         ),
//                       );
//                     },
//                   ),
//           ),
//           Padding(
//             padding: const EdgeInsets.all(16),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   dish.name,
//                   style: Theme.of(context).textTheme.headlineSmall,
//                 ),
//                 const SizedBox(height: 8),
//                 Text(
//                   'Rs ${dish.price}',
//                   style: Theme.of(context).textTheme.titleMedium,
//                 ),
//                 const SizedBox(height: 12),
//                 const _RatingsPlaceholder(),
//                 if (dish.dietaryFlags.isNotEmpty) ...[
//                   const SizedBox(height: 12),
//                   Wrap(
//                     spacing: 8,
//                     runSpacing: 8,
//                     children: dish.dietaryFlags
//                         .map(
//                           (f) => Chip(
//                             label: Text(f),
//                             visualDensity: VisualDensity.compact,
//                           ),
//                         )
//                         .toList(),
//                   ),
//                 ],
//                 const SizedBox(height: 12),
//                 Text(
//                   dish.description?.trim().isNotEmpty == true
//                       ? dish.description!.trim()
//                       : 'No description yet.',
//                   style: Theme.of(context).textTheme.bodyLarge,
//                 ),
//                 const SizedBox(height: 16),
//                 SizedBox(
//                   width: double.infinity,
//                   height: 48,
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
//         ],
//       ),
//     );
//   }
// }
//
// class _RatingsPlaceholder extends StatelessWidget {
//   const _RatingsPlaceholder();
//
//   @override
//   Widget build(BuildContext context) {
//     return Row(
//       children: const [
//         Icon(Icons.star, size: 18, color: Colors.amber),
//         SizedBox(width: 4),
//         Text('4.6'),
//         SizedBox(width: 8),
//         Text('(demo)'),
//       ],
//     );
//   }
// }
