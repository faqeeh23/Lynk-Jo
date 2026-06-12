import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'api_client.dart';

class MerchantStatsApi {
  final ApiClient _client;

  MerchantStatsApi(this._client);

  /// Get comprehensive merchant stats for a store
  Future<Map<String, dynamic>?> getStoreStats(String storeId) async {
    try {
      final response = await _client.get('/merchant/stats/$storeId');
      final data = response.data;
      if (data is Map && data['success'] == true) {
        return data['stats'] as Map<String, dynamic>?;
      }
      return null;
    } on DioException catch (e) {
      debugPrint('Error fetching merchant stats: ${e.message}');
      return null;
    }
  }
}
