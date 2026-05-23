class PromoCode {
  const PromoCode({
    required this.id,
    required this.dishId,
    this.code,
    this.discountPercent,
    this.discountAmount,
    this.freeDelivery = false,
    this.isActive = true,
    this.endsAt,
  });

  final String id;
  final String dishId;
  final String? code;
  final int? discountPercent;
  final num? discountAmount;
  final bool freeDelivery;
  final bool isActive;
  final DateTime? endsAt;

  bool get isLive {
    if (!isActive) return false;
    if (endsAt != null && !endsAt!.isAfter(DateTime.now())) return false;
    return hasBenefit;
  }

  bool get hasBenefit =>
      (discountPercent != null && discountPercent! > 0) ||
      (discountAmount != null && discountAmount! > 0) ||
      freeDelivery;

  num effectivePrice(num basePrice) {
    var price = basePrice;
    if (discountPercent != null && discountPercent! > 0) {
      price = basePrice * (1 - discountPercent! / 100);
    } else if (discountAmount != null && discountAmount! > 0) {
      price = basePrice - discountAmount!;
    }
    return price < 0 ? 0 : price;
  }

  num effectiveDeliveryFee(num baseFee) => freeDelivery ? 0 : baseFee;

  String get feedLabel {
    final parts = <String>[];
    if (discountPercent != null && discountPercent! > 0) {
      parts.add('${discountPercent!}% OFF');
    } else if (discountAmount != null && discountAmount! > 0) {
      parts.add('Rs ${discountAmount!.round()} OFF');
    }
    if (freeDelivery) parts.add('FREE DELIVERY');
    return parts.join(' · ');
  }

  PromoCode copyWith({bool? isActive}) {
    return PromoCode(
      id: id,
      dishId: dishId,
      code: code,
      discountPercent: discountPercent,
      discountAmount: discountAmount,
      freeDelivery: freeDelivery,
      isActive: isActive ?? this.isActive,
      endsAt: endsAt,
    );
  }

  factory PromoCode.fromJson(Map<String, dynamic> json) {
    DateTime? endsAt;
    final rawEnds = json['ends_at'];
    if (rawEnds != null) {
      endsAt = DateTime.tryParse(rawEnds.toString());
    }

    return PromoCode(
      id: json['id'].toString(),
      dishId: json['dish_id'].toString(),
      code: json['code']?.toString(),
      discountPercent: (json['discount_percent'] as num?)?.round(),
      discountAmount: json['discount_amount'] as num?,
      freeDelivery: json['free_delivery'] == true,
      isActive: json['is_active'] != false,
      endsAt: endsAt,
    );
  }
}
