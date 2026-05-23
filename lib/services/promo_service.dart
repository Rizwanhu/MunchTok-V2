import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/promo_code.dart';

class PromoService {
  PromoService._();

  static final PromoService instance = PromoService._();

  SupabaseClient get _db => Supabase.instance.client;

  /// Active promos visible to customers (feed, cart pricing).
  Future<Map<String, PromoCode>> fetchActiveForDishes(List<String> dishIds) async {
    final ids = dishIds.where((id) => id.trim().isNotEmpty).toSet().toList();
    if (ids.isEmpty) return const {};

    final rows = await _db
        .from('promo_codes')
        .select(
          'id, dish_id, code, discount_percent, discount_amount, free_delivery, is_active, ends_at',
        )
        .inFilter('dish_id', ids)
        .eq('is_active', true);

    final out = <String, PromoCode>{};
    for (final row in rows as List) {
      if (row is! Map<String, dynamic>) continue;
      final promo = PromoCode.fromJson(row);
      if (promo.isLive) {
        out[promo.dishId] = promo;
      }
    }
    return out;
  }

  /// Owner editor: latest promo row for a dish (active or ended).
  Future<PromoCode?> fetchForDishEditor(String dishId) async {
    final row = await _db
        .from('promo_codes')
        .select(
          'id, dish_id, code, discount_percent, discount_amount, free_delivery, is_active, ends_at',
        )
        .eq('dish_id', dishId)
        .maybeSingle();
    if (row == null) return null;
    return PromoCode.fromJson(row);
  }

  Future<void> saveDishPromo({
    required String dishId,
    required String restaurantId,
    required int? discountPercent,
    required num? discountAmount,
    required bool freeDelivery,
    String? code,
  }) async {
    final hasDiscount =
        (discountPercent != null && discountPercent > 0) ||
        (discountAmount != null && discountAmount > 0);
    if (!hasDiscount && !freeDelivery) {
      throw ArgumentError('Promo needs a discount or free delivery');
    }

    final promoCode = (code?.trim().isNotEmpty == true)
        ? code!.trim().toUpperCase()
        : _defaultCode(discountPercent: discountPercent, freeDelivery: freeDelivery);

    final payload = <String, dynamic>{
      'dish_id': dishId,
      'restaurant_id': restaurantId,
      'code': promoCode,
      'discount_percent': discountPercent,
      'discount_amount': discountAmount,
      'free_delivery': freeDelivery,
      'is_active': true,
    };

    final existing = await _db
        .from('promo_codes')
        .select('id')
        .eq('dish_id', dishId)
        .maybeSingle();

    if (existing != null) {
      await _db.from('promo_codes').update(payload).eq('dish_id', dishId);
    } else {
      await _db.from('promo_codes').insert(payload);
    }
  }

  Future<void> endPromo(String promoId) async {
    await _db.from('promo_codes').update({'is_active': false}).eq('id', promoId);
  }

  Future<void> endPromoForDish(String dishId) async {
    await _db
        .from('promo_codes')
        .update({'is_active': false})
        .eq('dish_id', dishId)
        .eq('is_active', true);
  }

  String _defaultCode({required int? discountPercent, required bool freeDelivery}) {
    if (discountPercent != null && discountPercent > 0) {
      return 'SAVE$discountPercent';
    }
    if (freeDelivery) return 'FREEDEL';
    return 'PROMO';
  }
}
