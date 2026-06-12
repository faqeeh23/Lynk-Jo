// lib/features/admin/services/home_config_api.dart
// API service for admin home config management

import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../core/models/home_config_model.dart';
import '../../../core/services/api_client.dart';

class HomeConfigApi {
  final ApiClient _api;

  HomeConfigApi(this._api);

  /// Get home configuration (admin)
  Future<HomeConfig> getConfig() async {
    try {
      final response = await _api.get('/admin/home-config');
      return HomeConfig.fromJson(response.data);
    } catch (e) {
      throw Exception('فشل في جلب إعدادات الصفحة الرئيسية: $e');
    }
  }

  /// Update home configuration
  Future<HomeConfig> updateConfig(Map<String, SectionConfig> sections) async {
    try {
      final response = await _api.put(
        '/admin/home-config',
        data: {
          'sections':
              sections.map((key, value) => MapEntry(key, value.toJson())),
        },
      );
      return HomeConfig.fromJson(response.data);
    } catch (e) {
      throw Exception('فشل في تحديث الإعدادات: $e');
    }
  }

  /// Reset to default configuration
  Future<HomeConfig> resetToDefault() async {
    try {
      final response = await _api.post('/admin/home-config/reset');
      return HomeConfig.fromJson(response.data['config']);
    } catch (e) {
      throw Exception('فشل في إعادة التعيين: $e');
    }
  }
}

/// Provider for HomeConfigApi
final homeConfigApiProvider = Provider<HomeConfigApi>((ref) {
  final api = ref.read(apiClientProvider);
  return HomeConfigApi(api);
});
