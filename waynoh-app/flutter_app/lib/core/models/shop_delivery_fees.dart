// lib/core/models/shop_delivery_fees.dart
class ShopDeliveryFees {
  final String shopId;
  final Map<String, double> fees;
  final double defaultFee;

  // Jordanian Governorates
  static const List<String> governorates = [
    'عمان',
    'إربد',
    'الزرقاء',
    'المفرق',
    'جرش',
    'عجلون',
    'الكرك',
    'الطفيلة',
    'معان',
    'العقبة',
    'مادبا',
    'البلقاء',
  ];

  const ShopDeliveryFees({
    required this.shopId,
    required this.fees,
    this.defaultFee = 3.0,
  });

  // Get delivery fee for a specific governorate
  double getFeeForGovernorate(String governorate) {
    return fees[governorate] ?? defaultFee;
  }

  // Factory from JSON
  factory ShopDeliveryFees.fromJson(Map<String, dynamic> json) {
    final feesMap = <String, double>{};
    if (json['fees'] != null) {
      (json['fees'] as Map<String, dynamic>).forEach((key, value) {
        feesMap[key] = (value as num).toDouble();
      });
    }

    return ShopDeliveryFees(
      shopId: json['shop_id'] ?? json['shopId'] ?? '',
      fees: feesMap,
      defaultFee: (json['default_fee'] ?? json['defaultFee'] ?? 3.0).toDouble(),
    );
  }

  // To JSON
  Map<String, dynamic> toJson() {
    return {
      'shop_id': shopId,
      'fees': fees,
      'default_fee': defaultFee,
    };
  }

  // Copy with
  ShopDeliveryFees copyWith({
    String? shopId,
    Map<String, double>? fees,
    double? defaultFee,
  }) {
    return ShopDeliveryFees(
      shopId: shopId ?? this.shopId,
      fees: fees ?? this.fees,
      defaultFee: defaultFee ?? this.defaultFee,
    );
  }
}
