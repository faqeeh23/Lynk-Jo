class Coupon {
  final String id;
  final String code;
  final String storeId;
  final String type; // 'percentage' or 'fixed'
  final double value;
  final double minOrder;
  final int maxUses;
  final int usedCount;
  final bool active;
  final String? expiresAt;
  final String? startsAt; // F12: scheduled coupon start
  final DateTime? createdAt;

  Coupon({
    required this.id,
    required this.code,
    required this.storeId,
    required this.type,
    required this.value,
    this.minOrder = 0,
    this.maxUses = 0,
    this.usedCount = 0,
    this.active = true,
    this.expiresAt,
    this.startsAt,
    this.createdAt,
  });

  factory Coupon.fromJson(Map<String, dynamic> json) {
    return Coupon(
      id: json['id'] ?? '',
      code: json['code'] ?? '',
      storeId: json['store_id'] ?? '',
      type: json['type'] ?? 'percentage',
      value: (json['value'] ?? 0).toDouble(),
      minOrder: (json['min_order'] ?? 0).toDouble(),
      maxUses: (json['max_uses'] ?? 0) is int
          ? json['max_uses']
          : (json['max_uses'] as num).toInt(),
      usedCount: (json['used_count'] ?? 0) is int
          ? json['used_count']
          : (json['used_count'] as num).toInt(),
      active: json['active'] ?? true,
      expiresAt: json['expires_at'],
      startsAt: json['starts_at'],
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  String get typeLabel => type == 'percentage' ? 'نسبة مئوية' : 'مبلغ ثابت';
  String get valueLabel => type == 'percentage' ? '$value%' : '$value دينار';

  bool get isExpired {
    if (expiresAt == null) return false;
    final expiry = DateTime.tryParse(expiresAt!);
    if (expiry == null) return false;
    return DateTime.now().isAfter(expiry);
  }

  /// F12: Returns 'scheduled' if coupon hasn't started yet, 'expired', or 'active'
  String get scheduleStatus {
    if (startsAt != null) {
      final start = DateTime.tryParse(startsAt!);
      if (start != null && DateTime.now().isBefore(start)) return 'scheduled';
    }
    if (isExpired) return 'expired';
    if (!active) return 'disabled';
    if (isUsedUp) return 'used_up';
    return 'active';
  }

  bool get isUsedUp => maxUses > 0 && usedCount >= maxUses;
}

class CouponValidationResult {
  final bool valid;
  final String message;
  final String? couponId;
  final String? code;
  final String? type;
  final double? value;
  final double? discount;

  CouponValidationResult({
    required this.valid,
    required this.message,
    this.couponId,
    this.code,
    this.type,
    this.value,
    this.discount,
  });

  factory CouponValidationResult.fromJson(Map<String, dynamic> json) {
    return CouponValidationResult(
      valid: json['valid'] ?? false,
      message: json['message'] ?? '',
      couponId: json['coupon_id'],
      code: json['code'],
      type: json['type'],
      value: json['value']?.toDouble(),
      discount: json['discount']?.toDouble(),
    );
  }
}
