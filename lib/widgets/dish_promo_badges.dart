import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/dish.dart';
import '../theme/app_theme.dart';

class DishPromoBadges extends StatelessWidget {
  const DishPromoBadges({
    super.key,
    required this.dish,
    this.compact = false,
    this.light = false,
  });

  final Dish dish;
  final bool compact;
  final bool light;

  @override
  Widget build(BuildContext context) {
    final promo = dish.activePromo;
    if (promo == null || !promo.isLive) return const SizedBox.shrink();

  final chips = <Widget>[];

    if (promo.discountPercent != null && promo.discountPercent! > 0) {
      chips.add(_PromoChip(
        label: '${promo.discountPercent!}% OFF',
        color: AppColors.accent,
        light: light,
        compact: compact,
      ));
    } else if (promo.discountAmount != null && promo.discountAmount! > 0) {
      chips.add(_PromoChip(
        label: 'Rs ${promo.discountAmount!.round()} OFF',
        color: AppColors.accent,
        light: light,
        compact: compact,
      ));
    }

    if (promo.freeDelivery) {
      chips.add(_PromoChip(
        label: 'FREE DELIVERY',
        color: const Color(0xFF22C55E),
        light: light,
        compact: compact,
      ));
    }

    if (chips.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: compact ? 6 : 8,
      runSpacing: compact ? 6 : 8,
      children: chips,
    );
  }
}

class DishPromoPriceRow extends StatelessWidget {
  const DishPromoPriceRow({
    super.key,
    required this.dish,
    this.priceStyle,
    this.strikeStyle,
    this.prefix = 'PKR ',
  });

  final Dish dish;
  final TextStyle? priceStyle;
  final TextStyle? strikeStyle;
  final String prefix;

  @override
  Widget build(BuildContext context) {
    final promo = dish.activePromo;
    final hasDiscount = promo != null &&
        promo.isLive &&
        dish.displayPrice < dish.price;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          '$prefix${dish.displayPrice.round()}',
          style: priceStyle,
        ),
        if (hasDiscount) ...[
          const SizedBox(width: 10),
          Text(
            '$prefix${dish.price.round()}',
            style: strikeStyle ??
                priceStyle?.copyWith(
                  decoration: TextDecoration.lineThrough,
                  decorationColor: Colors.white70,
                  color: Colors.white70,
                  fontSize: (priceStyle?.fontSize ?? 16) * 0.72,
                ),
          ),
        ],
      ],
    );
  }
}

class _PromoChip extends StatelessWidget {
  const _PromoChip({
    required this.label,
    required this.color,
    required this.light,
    required this.compact,
  });

  final String label;
  final Color color;
  final bool light;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 5,
      ),
      decoration: BoxDecoration(
        color: light ? color.withValues(alpha: 0.92) : color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(compact ? 8 : 10),
        border: light ? null : Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        style: GoogleFonts.dmSans(
          color: light ? Colors.white : color,
          fontSize: compact ? 10 : 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}
