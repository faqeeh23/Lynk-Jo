// lib/features/admin/data/data_sources/admin_remote_data_source.dart
// All raw admin API calls consolidated. Imports Dio for FormData/multipart.

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/exceptions/api_exception.dart';
import '../../../../core/models/admin_store_model.dart';
import '../../../../core/services/api_client.dart';
import '../../models/store_stats.dart';
import '../../services/admin_stores_api.dart';
import '../../services/featured_stores_api.dart';
import '../../services/store_stats_api.dart';

abstract interface class AdminRemoteDataSource {
  // Stats
  Future<List<StoreStats>> getStoreStats();
  Future<Map<String, dynamic>> getKpi();
  Future<Map<String, dynamic>> getRevenueStats({int days});
  Future<List<dynamic>> getTopProducts({int limit});
  Future<List<dynamic>> getOrderStatusDistribution();

  // Stores
  Future<List<Map<String, dynamic>>> getAdminStores();
  Future<Map<String, dynamic>> createAdminStore({required String name, required String email, required String password, required String package});
  Future<Map<String, dynamic>> updatePackage({required String storeId, required String package});

  // Featured
  Future<List<AdminStore>> getFeaturedStores();
  Future<List<AdminStore>> getAllAdminStores();
  Future<void> featureStore(String storeId, int days);
  Future<void> unfeatureStore(String storeId);

  // Notifications
  Future<List<Map<String, dynamic>>> getNotificationHistory();
  Future<Map<String, dynamic>> sendNotification(Map<String, dynamic> payload);

  // Subscriptions
  Future<List<dynamic>> getSubscriptions();
  Future<Map<String, dynamic>> updateSubscription(String storeId, Map<String, dynamic> data);

  // Store creation with media
  Future<Map<String, dynamic>> createStoreWithMedia({required Map<String, dynamic> fields, Uint8List? logoBytes, String? logoName, Uint8List? bannerBytes, String? bannerName});

  // Search
  Future<List<Map<String, dynamic>>> searchProducts(String query);
  Future<List<Map<String, dynamic>>> searchStores(String query);

  // Coupon / Compensation
  Future<List<Map<String, dynamic>>> getCouponCompensations();
  Future<void> updateCouponCompensation(String id, Map<String, dynamic> data);

  // Store subscriptions
  Future<List<Map<String, dynamic>>> getSubscriptionStores();
  Future<void> updateStoreSubscription(String storeId, Map<String, dynamic> data);

  // Audit log
  Future<List<Map<String, dynamic>>> getAuditLog({int limit});

  // Store approvals
  Future<List<Map<String, dynamic>>> getPendingStores();
  Future<void> approveStore(String storeId);
  Future<void> rejectStore(String storeId);

  // Store KPI (per-store dashboard)
  Future<Map<String, dynamic>> getStoreKpi(String storeId);

  // CSV/Excel export
  Future<String> exportData(String type);
}

class AdminRemoteDataSourceImpl implements AdminRemoteDataSource {
  AdminRemoteDataSourceImpl({
    required ApiClient apiClient,
    required AdminStoresApi adminStoresApi,
    required FeaturedStoresApi featuredStoresApi,
    required StoreStatsApi storeStatsApi,
  })  : _client = apiClient,
        _adminStores = adminStoresApi,
        _featured = featuredStoresApi,
        _stats = storeStatsApi;

  final ApiClient _client;
  final AdminStoresApi _adminStores;
  final FeaturedStoresApi _featured;
  final StoreStatsApi _stats;

  @override
  Future<List<StoreStats>> getStoreStats() => _stats.getStoreStats();

  @override
  Future<Map<String, dynamic>> getKpi() async {
    final res = await _client.get('/api/admin/kpi');
    return (res.data['kpi'] as Map<String, dynamic>?) ?? {};
  }

  @override
  Future<Map<String, dynamic>> getRevenueStats({int days = 14}) async {
    final res = await _client.get('/api/admin/stats/revenue?days=$days');
    return res.data as Map<String, dynamic>;
  }

  @override
  Future<List<dynamic>> getTopProducts({int limit = 5}) async {
    final res = await _client.get('/api/admin/stats/top-products?limit=$limit');
    return (res.data['products'] as List<dynamic>?) ?? [];
  }

  @override
  Future<List<dynamic>> getOrderStatusDistribution() async {
    final res = await _client.get('/api/admin/stats/order-status-distribution');
    return (res.data['distribution'] as List<dynamic>?) ?? [];
  }

  @override
  Future<List<Map<String, dynamic>>> getAdminStores() => _adminStores.getStores();

  @override
  Future<Map<String, dynamic>> createAdminStore({
    required String name,
    required String email,
    required String password,
    required String package,
  }) => _adminStores.createStore(name: name, email: email, password: password, package: package);

  @override
  Future<Map<String, dynamic>> updatePackage({required String storeId, required String package}) =>
      _adminStores.updatePackage(storeId: storeId, package: package);

  @override
  Future<List<AdminStore>> getFeaturedStores() => _featured.getFeaturedStores();

  @override
  Future<List<AdminStore>> getAllAdminStores() => _featured.getAllStores();

  @override
  Future<void> featureStore(String storeId, int days) =>
      _featured.featureStore(storeId, days);

  @override
  Future<void> unfeatureStore(String storeId) =>
      _featured.unfeatureStore(storeId);

  @override
  Future<List<Map<String, dynamic>>> getNotificationHistory() async {
    final res = await _client.get('/api/admin/notifications/history?limit=20');
    if (res.data['success'] == true) {
      return List<Map<String, dynamic>>.from(res.data['notifications'] ?? []);
    }
    return [];
  }

  @override
  Future<Map<String, dynamic>> sendNotification(
      Map<String, dynamic> payload) async {
    final res = await _client.post('/api/admin/notifications/send', data: payload);
    return res.data as Map<String, dynamic>;
  }

  @override
  Future<List<dynamic>> getSubscriptions() async {
    final res = await _client.get('/api/admin/subscriptions');
    return (res.data['subscriptions'] as List<dynamic>?) ?? [];
  }

  @override
  Future<Map<String, dynamic>> updateSubscription(
      String storeId, Map<String, dynamic> data) async {
    final res = await _client.put('/api/admin/subscriptions/$storeId', data: data);
    return res.data as Map<String, dynamic>;
  }

  @override
  Future<Map<String, dynamic>> createStoreWithMedia({
    required Map<String, dynamic> fields,
    Uint8List? logoBytes,
    String? logoName,
    Uint8List? bannerBytes,
    String? bannerName,
  }) async {
    try {
      final formMap = <String, dynamic>{};
      fields.forEach((k, v) {
        if (v != null) formMap[k] = v;
      });
      if (logoBytes != null) {
        formMap['logo'] = MultipartFile.fromBytes(logoBytes, filename: logoName ?? 'logo.jpg');
      }
      if (bannerBytes != null) {
        formMap['banner'] = MultipartFile.fromBytes(bannerBytes, filename: bannerName ?? 'banner.jpg');
      }
      final res = await _client.post('/stores', data: FormData.fromMap(formMap));
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      debugPrint('createStoreWithMedia error: $e');
      rethrow;
    }
  }

  // ── Coupon / Compensation ─────────────────────────────────────────────

  @override
  Future<List<Map<String, dynamic>>> getCouponCompensations() async {
    final res = await _client.get('/admin/coupon-compensation');
    final raw = res.data as List<dynamic>? ?? [];
    return raw.cast<Map<String, dynamic>>();
  }

  @override
  Future<void> updateCouponCompensation(String id, Map<String, dynamic> data) async {
    await _client.patch('/admin/coupon-compensation/$id', data: data);
  }

  // ── Store subscriptions ───────────────────────────────────────────────

  @override
  Future<List<Map<String, dynamic>>> getSubscriptionStores() async {
    final res = await _client.get('/stores');
    final raw = (res.data['stores'] ?? res.data) as List<dynamic>? ?? [];
    return raw.cast<Map<String, dynamic>>();
  }

  @override
  Future<void> updateStoreSubscription(String storeId, Map<String, dynamic> data) async {
    await _client.put('/stores/$storeId', data: data);
  }

  // ── Audit log ─────────────────────────────────────────────────────────

  @override
  Future<List<Map<String, dynamic>>> getAuditLog({int limit = 200}) async {
    final res = await _client.get('/admin/audit-log?limit=$limit');
    final raw = res.data as List<dynamic>? ?? [];
    return raw.cast<Map<String, dynamic>>();
  }

  // ── Store approvals ───────────────────────────────────────────────────

  @override
  Future<List<Map<String, dynamic>>> getPendingStores() async {
    final res = await _client.get('/admin/stores/pending');
    final raw = (res.data['stores'] ?? res.data) as List<dynamic>? ?? [];
    return raw.cast<Map<String, dynamic>>();
  }

  @override
  Future<void> approveStore(String storeId) async {
    await _client.put('/admin/stores/$storeId/approve');
  }

  @override
  Future<void> rejectStore(String storeId) async {
    await _client.put('/admin/stores/$storeId/reject');
  }

  // ── Store KPI ─────────────────────────────────────────────────────────

  @override
  Future<Map<String, dynamic>> getStoreKpi(String storeId) async {
    final res = await _client.get('/api/admin/store-kpi/$storeId');
    return res.data as Map<String, dynamic>;
  }

  @override
  Future<String> exportData(String type) async {
    final res = await _client.get(
      '/admin/export/$type',
      options: Options(responseType: ResponseType.plain),
    );
    return res.data?.toString() ?? '';
  }

  @override
  Future<List<Map<String, dynamic>>> searchProducts(String query) async {
    final res = await _client.post('/products/search', data: {'query': query});
    final raw = (res.data['results'] ?? res.data) as List<dynamic>? ?? [];
    return raw.take(6).map((item) => {
      'id': item['id']?.toString() ?? '',
      'name': item['name']?.toString() ?? item['title']?.toString() ?? '',
      'price': item['price']?.toString() ?? '',
      'image': item['main_image']?.toString() ?? item['image']?.toString() ?? '',
    }).toList();
  }

  @override
  Future<List<Map<String, dynamic>>> searchStores(String query) async {
    final res = await _client.get('/api/stores?search=$query&limit=6');
    final raw = (res.data is List ? res.data : res.data['stores']) as List<dynamic>? ?? [];
    return raw.take(6).map((item) => {
      'id': item['id']?.toString() ?? '',
      'name': item['name']?.toString() ?? item['store_name']?.toString() ?? '',
      'image': item['logo']?.toString() ?? item['image']?.toString() ?? '',
    }).toList();
  }
}
