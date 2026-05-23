import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../bloc/cart_cubit.dart';
import '../../models/dish.dart';
import '../../theme/app_theme.dart';
import '../../widgets/dish_promo_badges.dart';

class DishDetailScreen extends StatelessWidget {
  const DishDetailScreen({super.key, required this.dish});

  final Dish dish;

  @override
  Widget build(BuildContext context) {
    final flags = dish.dietaryFlags;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        title: Text(
          dish.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.dmSans(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: dish.mediaUrl.trim().isEmpty
                ? const ColoredBox(
                    color: AppColors.surfaceAlt,
                    child: Center(
                      child: Icon(Icons.restaurant_rounded, color: AppColors.textMuted, size: 48),
                    ),
                  )
                : Image.network(
                    dish.mediaUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const ColoredBox(
                      color: AppColors.surfaceAlt,
                      child: Center(
                        child: Icon(Icons.broken_image_outlined, color: AppColors.textMuted, size: 48),
                      ),
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (dish.hasActivePromo) ...[
                  DishPromoBadges(dish: dish),
                  const SizedBox(height: 10),
                ],
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'PKR ${dish.displayPrice.round()}',
                      style: GoogleFonts.bebasNeue(
                        color: AppColors.accent,
                        fontSize: 36,
                        letterSpacing: 0.5,
                      ),
                    ),
                    if (dish.displayPrice < dish.price) ...[
                      const SizedBox(width: 10),
                      Text(
                        'PKR ${dish.price.round()}',
                        style: GoogleFonts.bebasNeue(
                          color: AppColors.textMuted,
                          fontSize: 22,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    ],
                  ],
                ),
                if (dish.displayDeliveryFee == 0 && dish.deliveryFee > 0) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Free delivery with active promo',
                    style: GoogleFonts.dmSans(
                      color: AppColors.success,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                if (dish.cuisine != null && dish.cuisine!.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    dish.cuisine!.trim(),
                    style: GoogleFonts.dmSans(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                if (flags.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: flags
                        .map(
                          (f) => Chip(
                            label: Text(
                              f,
                              style: GoogleFonts.dmSans(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.accentSoft,
                              ),
                            ),
                            backgroundColor: AppColors.accent.withValues(alpha: 0.12),
                            side: BorderSide.none,
                            visualDensity: VisualDensity.compact,
                          ),
                        )
                        .toList(),
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  dish.description?.trim().isNotEmpty == true
                      ? dish.description!.trim()
                      : 'No description yet.',
                  style: GoogleFonts.dmSans(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () {
                      final cart = context.read<CartCubit>();
                      final ok = cart.tryAddDish(dish);
                      if (ok) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Added to cart')),
                        );
                        return;
                      }
                      showModalBottomSheet<void>(
                        context: context,
                        backgroundColor: AppColors.surface,
                        builder: (ctx) {
                          return Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Start a new cart?',
                                  style: GoogleFonts.dmSans(
                                    color: AppColors.textPrimary,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Your cart already has items from another restaurant. Clear it to add this item.',
                                  style: GoogleFonts.dmSans(color: AppColors.textSecondary, height: 1.4),
                                ),
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () => Navigator.pop(ctx),
                                        child: const Text('Cancel'),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: FilledButton(
                                        onPressed: () {
                                          context.read<CartCubit>().clearAndAdd(dish);
                                          Navigator.pop(ctx);
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(content: Text('Cart cleared. Added item.')),
                                          );
                                        },
                                        child: const Text('Clear & add'),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                    child: Text(
                      'Add to cart',
                      style: GoogleFonts.dmSans(fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
