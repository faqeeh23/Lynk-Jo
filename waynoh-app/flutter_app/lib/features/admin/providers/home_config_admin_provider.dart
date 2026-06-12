// lib/features/admin/providers/home_config_admin_provider.dart
// Admin provider for home configuration management

import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../core/models/home_config_model.dart';
import '../services/home_config_api.dart';

// Admin home config provider
final adminHomeConfigProvider =
    FutureProvider.autoDispose<HomeConfig>((ref) async {
  final api = ref.read(homeConfigApiProvider);
  return await api.getConfig();
});

// Notifier for updating config
class HomeConfigNotifier extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() {
    return const AsyncValue.data(null);
  }

  HomeConfigApi get _api => ref.read(homeConfigApiProvider);

  Future<void> updateConfig(Map<String, SectionConfig> sections) async {
    state = const AsyncValue.loading();
    try {
      await _api.updateConfig(sections);
      state = const AsyncValue.data(null);

      // Refresh the config provider
      ref.invalidate(adminHomeConfigProvider);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  Future<void> resetToDefault() async {
    state = const AsyncValue.loading();
    try {
      await _api.resetToDefault();
      state = const AsyncValue.data(null);

      // Refresh the config provider
      ref.invalidate(adminHomeConfigProvider);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }
}

final homeConfigNotifierProvider =
    NotifierProvider<HomeConfigNotifier, AsyncValue<void>>(() {
  return HomeConfigNotifier();
});
