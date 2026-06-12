// lib/features/admin/services/store_stats_api.dart
// API Service for Store Statistics

import 'package:dio/dio.dart';
import '../../../core/services/api_client.dart';
import '../../../core/exceptions/api_exception.dart';
import '../models/store_stats.dart';

class StoreStatsApi {
  final ApiClient _client;

  StoreStatsApi(this._client);

  /// Get all stores statistics (admin only)
  Future<List<StoreStats>> getStoreStats() async {
    try {
      final response = await _client.get('/api/admin/stores/stats');

      if (response.data['success'] == true && response.data['stats'] != null) {
        final List<dynamic> statsData = response.data['stats'];
        return statsData.map((json) => StoreStats.fromJson(json)).toList();
      }

      throw ApiException(
        message: 'Invalid response format',
        arabicMessage: 'خطأ في تنسيق البيانات',
      );
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ أثناء تحميل إحصائيات المتاجر',
      );
    }
  }
}
