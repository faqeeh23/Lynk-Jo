// lib/core/models/store_stats_model.dart
// Store Statistics Model

class StoreStats {
  final String storeId;
  final String storeName;
  final String? storeLogo;
  final int totalOrders;
  final int successfulOrders;
  final int failedOrders;

  StoreStats({
    required this.storeId,
    required this.storeName,
    this.storeLogo,
    required this.totalOrders,
    required this.successfulOrders,
    required this.failedOrders,
  });

  /// Calculate success rate percentage
  double get successRate {
    if (totalOrders == 0) return 0;
    return (successfulOrders / totalOrders) * 100;
  }

  /// Calculate failure rate percentage
  double get failureRate {
    if (totalOrders == 0) return 0;
    return (failedOrders / totalOrders) * 100;
  }

  /// Create StoreStats from JSON (API response)
  factory StoreStats.fromJson(Map<String, dynamic> json) {
    return StoreStats(
      storeId: json['store_id']?.toString() ?? '',
      storeName: json['store_name'] ?? '',
      storeLogo: json['store_logo'],
      totalOrders: json['total_orders'] ?? 0,
      successfulOrders: json['successful_orders'] ?? 0,
      failedOrders: json['failed_orders'] ?? 0,
    );
  }

  /// Convert StoreStats to JSON
  Map<String, dynamic> toJson() {
    return {
      'store_id': storeId,
      'store_name': storeName,
      'store_logo': storeLogo,
      'total_orders': totalOrders,
      'successful_orders': successfulOrders,
      'failed_orders': failedOrders,
    };
  }

  /// Copy with method
  StoreStats copyWith({
    String? storeId,
    String? storeName,
    String? storeLogo,
    int? totalOrders,
    int? successfulOrders,
    int? failedOrders,
  }) {
    return StoreStats(
      storeId: storeId ?? this.storeId,
      storeName: storeName ?? this.storeName,
      storeLogo: storeLogo ?? this.storeLogo,
      totalOrders: totalOrders ?? this.totalOrders,
      successfulOrders: successfulOrders ?? this.successfulOrders,
      failedOrders: failedOrders ?? this.failedOrders,
    );
  }
}
