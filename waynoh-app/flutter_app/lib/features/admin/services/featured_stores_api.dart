// lib/features/admin/services/featured_stores_api.dart
// API service for managing featured stores in admin panel

import '../../../core/models/admin_store_model.dart';
import '../../../core/services/api_client.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class FeaturedStoresApi {
  final ApiClient _api;

  FeaturedStoresApi(this._api);

  /// Get all featured stores (including expired)
  Future<List<AdminStore>> getFeaturedStores() async {
    try {
      final response = await _api.get('/admin/stores/featured');
      final stores = (response.data['stores'] as List)
          .map((s) => AdminStore.fromJson(s))
          .toList();
      return stores;
    } catch (e) {
      throw Exception('فشل في جلب المتاجر المميزة: $e');
    }
  }

  /// Get all stores
  Future<List<AdminStore>> getAllStores() async {
    try {
      final response = await _api.get('/stores', queryParameters: {
        'admin_mode': true,
      });
      final stores = (response.data['stores'] as List)
          .map((s) => AdminStore.fromJson(s))
          .toList();
      return stores;
    } catch (e) {
      throw Exception('فشل في جلب المتاجر: $e');
    }
  }

  /// Make a store featured
  Future<void> featureStore(String storeId, int subscriptionDays) async {
    try {
      await _api.post(
        '/admin/stores/$storeId/feature',
        data: {'subscription_days': subscriptionDays},
      );
    } catch (e) {
      throw Exception('فشل في جعل المتجر مميز: $e');
    }
  }

  /// Remove featured status from a store
  Future<void> unfeatureStore(String storeId) async {
    try {
      await _api.delete('/admin/stores/$storeId/feature');
    } catch (e) {
      throw Exception('فشل في إلغاء حالة المتجر المميز: $e');
    }
  }
}

/// Provider for FeaturedStoresApi
final featuredStoresApiProvider = Provider<FeaturedStoresApi>((ref) {
  final api = ref.read(apiClientProvider);
  return FeaturedStoresApi(api);
});
