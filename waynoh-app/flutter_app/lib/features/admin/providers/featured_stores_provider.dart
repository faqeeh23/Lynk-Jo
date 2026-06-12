// lib/features/admin/providers/featured_stores_provider.dart
// Depends only on [AdminRepository].

import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../core/models/admin_store_model.dart';
import '../presentation/providers/admin_repository_provider.dart';

final featuredStoresProvider =
    FutureProvider.autoDispose<List<AdminStore>>((ref) async {
  final result = await ref.read(adminRepositoryProvider).getFeaturedStores();
  return result.fold((f) => throw Exception(f.message), (v) => v);
});

final allStoresProvider =
    FutureProvider.autoDispose<List<AdminStore>>((ref) async {
  final result = await ref.read(adminRepositoryProvider).getAllAdminStores();
  return result.fold((f) => throw Exception(f.message), (v) => v);
});

class FeaturedStoresNotifier extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncValue.data(null);

  Future<void> featureStore(String storeId, int days) async {
    state = const AsyncValue.loading();
    final result =
        await ref.read(adminRepositoryProvider).featureStore(storeId, days);
    result.fold(
      (failure) {
        state = AsyncValue.error(failure.message, StackTrace.current);
        throw Exception(failure.message);
      },
      (_) {
        state = const AsyncValue.data(null);
        ref.invalidate(featuredStoresProvider);
        ref.invalidate(allStoresProvider);
      },
    );
  }

  Future<void> unfeatureStore(String storeId) async {
    state = const AsyncValue.loading();
    final result =
        await ref.read(adminRepositoryProvider).unfeatureStore(storeId);
    result.fold(
      (failure) {
        state = AsyncValue.error(failure.message, StackTrace.current);
        throw Exception(failure.message);
      },
      (_) {
        state = const AsyncValue.data(null);
        ref.invalidate(featuredStoresProvider);
        ref.invalidate(allStoresProvider);
      },
    );
  }
}

final featuredStoresNotifierProvider =
    NotifierProvider<FeaturedStoresNotifier, AsyncValue<void>>(
        FeaturedStoresNotifier.new);
