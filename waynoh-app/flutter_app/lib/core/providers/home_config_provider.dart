// lib/core/providers/home_config_provider.dart
// Provider for home screen configuration

import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/home_config_model.dart';
import '../services/api_client.dart';

final homeConfigProvider = FutureProvider.autoDispose<HomeConfig>((ref) async {
  final api = ref.read(apiClientProvider);

  try {
    final response = await api.get('/home-config');
    return HomeConfig.fromJson(response.data);
  } catch (e) {
    // Return default config on error
    return HomeConfig(
      sections: {
        'categories': SectionConfig(enabled: true, order: 1),
        'featured_stores': SectionConfig(enabled: true, order: 2),
        'banners': SectionConfig(enabled: true, order: 3),
        'flash_sales': SectionConfig(enabled: false, order: 4),
        'new_arrivals': SectionConfig(enabled: true, order: 5),
        'trending': SectionConfig(enabled: true, order: 6),
      },
    );
  }
});
