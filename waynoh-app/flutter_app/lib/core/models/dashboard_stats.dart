// lib/core/models/dashboard_stats.dart
// Model for Admin Dashboard Statistics

class DashboardStats {
  final int bannersCount;
  final int storesCount;
  final int productsCount;
  final int usersCount;
  final int successfulOrders;
  final int pendingRequests;

  DashboardStats({
    required this.bannersCount,
    required this.storesCount,
    required this.productsCount,
    required this.usersCount,
    required this.successfulOrders,
    this.pendingRequests = 0,
  });

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    return DashboardStats(
      bannersCount: (json['banners_count'] ?? 0).toInt(),
      storesCount: (json['stores_count'] ?? 0).toInt(),
      productsCount: (json['products_count'] ?? 0).toInt(),
      usersCount: (json['users_count'] ?? 0).toInt(),
      successfulOrders: (json['successful_orders'] ?? 0).toInt(),
      pendingRequests: (json['pending_requests'] ?? 0).toInt(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'banners_count': bannersCount,
      'stores_count': storesCount,
      'products_count': productsCount,
      'users_count': usersCount,
      'successful_orders': successfulOrders,
      'pending_requests': pendingRequests,
    };
  }
}
