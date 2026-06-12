// lib/features/admin/models/store_stats.dart
// Store Statistics Model for Admin Dashboard

class StoreStats {
  final String storeId;
  final String storeName;
  final String? storeLogo;
  final int totalProducts;
  final int totalOrders;
  final int successfulOrders;
  final int failedOrders;
  final double successRate;
  final bool isActive;
  final String package;

  StoreStats({
    required this.storeId,
    required this.storeName,
    this.storeLogo,
    required this.totalProducts,
    required this.totalOrders,
    required this.successfulOrders,
    required this.failedOrders,
    required this.successRate,
    required this.isActive,
    required this.package,
  });

  factory StoreStats.fromJson(Map<String, dynamic> json) {
    return StoreStats(
      storeId: json['store_id'] ?? '',
      storeName: json['store_name'] ?? 'متجر بدون اسم',
      storeLogo: json['store_logo'],
      totalProducts: (json['total_products'] ?? 0).toInt(),
      totalOrders: (json['total_orders'] ?? 0).toInt(),
      successfulOrders: (json['successful_orders'] ?? 0).toInt(),
      failedOrders: (json['failed_orders'] ?? 0).toInt(),
      successRate: (json['success_rate'] ?? 0.0).toDouble(),
      isActive: json['is_active'] ?? true,
      package: json['package'] ?? 'standard',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'store_id': storeId,
      'store_name': storeName,
      'store_logo': storeLogo,
      'total_products': totalProducts,
      'total_orders': totalOrders,
      'successful_orders': successfulOrders,
      'failed_orders': failedOrders,
      'success_rate': successRate,
      'is_active': isActive,
      'package': package,
    };
  }
}
