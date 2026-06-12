// lib/features/admin/services/admin_stores_api.dart
// API service for admin stores management

import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../../../core/services/api_client.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class AdminStoresApi {
  final ApiClient _api;

  AdminStoresApi(this._api);

  /// Fetch all stores for admin management
  Future<List<Map<String, dynamic>>> getStores() async {
    try {
      final response = await _api.get('/admin/stores');
      final data = response.data;
      if (data['success'] == true && data['stores'] != null) {
        return List<Map<String, dynamic>>.from(data['stores']);
      }
      return [];
    } catch (e) {
      debugPrint('❌ AdminStoresApi.getStores error: $e');
      rethrow;
    }
  }

  /// Update store package type (standard / pro / premium)
  Future<Map<String, dynamic>> updatePackage({
    required String storeId,
    required String package,
  }) async {
    try {
      final response = await _api.put('/stores/$storeId',
          data: FormData.fromMap({
            'package': package.toLowerCase(),
          }));
      return Map<String, dynamic>.from(response.data);
    } catch (e) {
      debugPrint('❌ AdminStoresApi.updatePackage error: $e');
      rethrow;
    }
  }

  /// Create a new store via admin endpoint
  Future<Map<String, dynamic>> createStore({
    required String name,
    required String email,
    required String password,
    required String package,
  }) async {
    try {
      final response = await _api.post('/admin/stores', data: {
        'name': name,
        'email': email,
        'password': password,
        'package': package,
      });
      return Map<String, dynamic>.from(response.data);
    } catch (e) {
      debugPrint('❌ AdminStoresApi.createStore error: $e');
      rethrow;
    }
  }
}

/// Provider for AdminStoresApi
final adminStoresApiProvider = Provider<AdminStoresApi>((ref) {
  final api = ref.read(apiClientProvider);
  return AdminStoresApi(api);
});
