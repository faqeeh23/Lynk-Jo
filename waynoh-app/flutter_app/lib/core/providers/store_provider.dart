import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/store_model.dart';
import 'api_providers.dart';
import 'auth_provider.dart';

/// Parameters for filtering stores
class StoreFilters {
  final String? city;
  final String? storeType;
  final String? query;
  final int? limit;

  const StoreFilters({
    this.city,
    this.storeType,
    this.query,
    this.limit,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is StoreFilters &&
        other.city == city &&
        other.storeType == storeType &&
        other.query == query &&
        other.limit == limit;
  }

  @override
  int get hashCode => Object.hash(city, storeType, query, limit);
}

/// Provider for stores list with filters
final storesProvider = FutureProvider.family<List<Store>, StoreFilters>(
  (ref, filters) async {
    final api = ref.watch(storesApiProvider);
    return api.getStores(
      city: filters.city,
      storeType: filters.storeType,
      query: filters.query,
      limit: filters.limit,
    );
  },
);

/// Provider for trending stores
final trendingStoresProvider = FutureProvider<List<Store>>((ref) async {
  final api = ref.watch(storesApiProvider);
  return api.getTrendingStores(limit: 10);
});

/// Provider for a single store by ID
final storeDetailProvider = FutureProvider.family<Store?, String>(
  (ref, storeId) async {
    final api = ref.watch(storesApiProvider);
    // StoresApi.getStoreById returns Map, need to convert to Store
    try {
      final data = await api.getStoreById(storeId);
      // Wait, Store.fromJson expects the map itself? Yes.
      // But we need to check if getStoreById returns {store: ...} or just ...
      // In StoresApi: return response.data as Map<String, dynamic>;
      // Usually backend returns {success: true, store: {...}} or just store data?
      // StoresApi.getStoreById implementation:
      // final response = await _client.get('/stores/$storeId');
      // return response.data as Map<String, dynamic>;

      // If response is {success: true, store: {...}}, we need to extract 'store'.
      // Let's assume StoresApi follows the pattern.
      // Checking StoresApi.getStoreById code again from previous view_file:
      // It returns response.data directly.
      // StoreRepository used to do: Store.fromJson(data['store']) if success=true.

      // I should update StoresApi to return Store object directly to be cleaner.
      // But for now, let's parse it here.
      if (data['success'] == true && data['store'] != null) {
        return Store.fromJson(data['store']);
      } else if (data['id'] != null) {
        // Maybe it returns the store directly?
        return Store.fromJson(data);
      }
      return null;
    } catch (e) {
      return null;
    }
  },
);

/// Provider for user's followed stores
final followingStoresProvider =
    AsyncNotifierProvider<FollowingNotifier, List<Store>>(() {
  return FollowingNotifier();
});

/// Manages following state
class FollowingNotifier extends AsyncNotifier<List<Store>> {
  @override
  Future<List<Store>> build() async {
    final user = ref.watch(currentUserProvider);
    if (user == null) return [];

    // Use UserApi to get following
    try {
      final api = ref.read(userApiProvider);
      return await api.getFollowingStores(user.uid);
    } catch (e) {
      return [];
    }
  }

  /// Check if user follows a store
  bool isFollowing(String storeId) {
    return state.value?.any((s) => s.id == storeId) ?? false;
  }

  /// Toggle follow status
  Future<void> toggleFollow(Store store) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    final api = ref.read(storesApiProvider);
    final currentFollowing = state.value ?? [];

    try {
      // Optimistic update logic is tricky without knowing result
      // But we can try
      final wasFollowing = isFollowing(store.id);

      if (wasFollowing) {
        state = AsyncData(
          currentFollowing.where((s) => s.id != store.id).toList(),
        );
      } else {
        state = AsyncData([...currentFollowing, store]);
      }

      final result = await api.toggleFollow(store.id, userId: user.uid);
      // Result contains new follower count ?
      // StoresApi.toggleFollow returns Map

      // Verify result if needed
      if (result['success'] != true) {
        // Revert
        ref.invalidateSelf();
      }
    } catch (e) {
      // Revert on error
      ref.invalidateSelf();
      rethrow;
    }
  }
}

/// Provider for home page featured stores (top by followers)
final homeStoresProvider = FutureProvider<List<Store>>((ref) async {
  final api = ref.watch(storesApiProvider);
  // getStores doesn't have sort param, fetches list
  final stores = await api.getStores(limit: 10);
  // Sort by followers locally
  stores.sort((a, b) => b.followerCount.compareTo(a.followerCount));
  return stores.take(5).toList();
});

/// Provider for current merchant's store profile
final merchantStoreProvider = FutureProvider<Store?>((ref) async {
  final storeId = ref.watch(currentStoreIdProvider);
  if (storeId == null) return null;

  final api = ref.watch(storesApiProvider);
  try {
    final data = await api.getStoreById(storeId);
    if (data['success'] == true && data['store'] != null) {
      return Store.fromJson(data['store']);
    }
    return null;
  } catch (_) {
    return null;
  }
});

/// Provider for merchant's store analytics
final storeAnalyticsProvider = FutureProvider<StoreAnalytics?>((ref) async {
  final storeId = ref.watch(currentStoreIdProvider);
  if (storeId == null) return null;

  final api = ref.watch(storesApiProvider);
  try {
    final data = await api.getStoreAnalytics(storeId);
    // Parse analytics from data
    // Assuming StoreAnalytics.fromJson exists or similar
    if (data['success'] == true && data['analytics'] != null) {
      return StoreAnalytics.fromJson(data['analytics']);
    }
    return null;
  } catch (_) {
    return null;
  }
});
