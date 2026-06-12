// lib/core/providers/favorites_provider.dart
// Favorites state — depends ONLY on [FavoritesRepository].
// No direct Dio, FavoritesApi, or ApiClient imports.

import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../error/failures.dart';
import '../models/product_model.dart';
import '../services/hive_cache_service.dart';
import 'repository_providers.dart';

// ── Notifier ──────────────────────────────────────────────────────────────────

class FavoritesNotifier extends Notifier<AsyncValue<List<Product>>> {
  @override
  AsyncValue<List<Product>> build() {
    _loadFavorites();
    return const AsyncValue.loading();
  }

  Future<void> _loadFavorites() async {
    state = const AsyncValue.loading();
    await _fetchFavorites();
  }

  Future<void> _silentRefresh() async {
    await _fetchFavorites();
  }

  Future<void> _fetchFavorites() async {
    // Serve stale cache first for instant offline display
    final cache = HiveCacheService();
    final cached = await cache.getList(CacheKeys.favoritesList, boxName: 'favorites');
    if (cached != null && state.value == null) {
      final stale = cached.map((e) => Product.fromJson(e as Map<String, dynamic>)).toList();
      state = AsyncValue.data(stale);
    }

    final result = await ref.read(favoritesRepositoryProvider).getFavorites();
    result.fold(
      (failure) {
        // 401/403 — user not authenticated; show empty list silently
        if (failure.message.contains('401') || failure.message.contains('403') ||
            failure is AuthFailure) {
          state = const AsyncValue.data([]);
          return;
        }
        if (state.value == null) {
          state = AsyncValue.error(failure.message, StackTrace.current);
        }
      },
      (favorites) async {
        state = AsyncValue.data(favorites);
        await cache.setList(
          CacheKeys.favoritesList,
          favorites.map((p) => p.toJson()).toList(),
          boxName: 'favorites',
          ttlSeconds: CacheTTL.favorites,
        );
      },
    );
  }

  Future<void> addToFavorites(Product product) async {
    final previousState = state;
    state.whenData((favorites) {
      if (!favorites.any((p) => p.id == product.id)) {
        state = AsyncValue.data([...favorites, product.copyWith(isFavorite: true)]);
      }
    });

    final result = await ref.read(favoritesRepositoryProvider).addToFavorites(product.id);
    result.fold(
      (failure) {
        if (failure.message.contains('400') && failure.message.toLowerCase().contains('already')) {
          return; // Already a favourite — no-op
        }
        state = previousState;
      },
      (_) async => _silentRefresh(),
    );
  }

  Future<void> removeFromFavorites(String productId) async {
    final previousState = state;
    state.whenData((favorites) {
      state = AsyncValue.data(favorites.where((p) => p.id != productId).toList());
    });

    final result =
        await ref.read(favoritesRepositoryProvider).removeFromFavorites(productId);
    result.fold(
      (failure) => state = previousState,
      (_) async => _silentRefresh(),
    );
  }

  Future<void> toggleFavorite(Product product) async {
    final isFav = state.value?.any((p) => p.id == product.id) ?? false;
    if (isFav) {
      await removeFromFavorites(product.id);
    } else {
      await addToFavorites(product);
    }
  }

  Future<void> refresh() async => _silentRefresh();

  bool isFavorite(String productId) =>
      state.value?.any((p) => p.id == productId) ?? false;
}

// ── Providers ─────────────────────────────────────────────────────────────────

final favoritesProvider =
    NotifierProvider<FavoritesNotifier, AsyncValue<List<Product>>>(
        FavoritesNotifier.new);

final isFavoriteProvider = Provider.family<bool, String>((ref, productId) {
  final favorites = ref.watch(favoritesProvider);
  return favorites.value?.any((p) => p.id == productId) ?? false;
});

final favoritesCountProvider = Provider<int>((ref) {
  final favorites = ref.watch(favoritesProvider);
  return favorites.value?.length ?? 0;
});
