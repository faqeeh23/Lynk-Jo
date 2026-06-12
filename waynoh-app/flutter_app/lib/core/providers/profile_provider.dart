// lib/core/providers/profile_provider.dart
// Clean Architecture: Profile data management with Riverpod

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter/foundation.dart';
import 'api_providers.dart';
import 'auth_provider.dart';
import 'repository_providers.dart';

/// Profile statistics data class
class ProfileStats {
  final int favoritesCount;
  final int followingCount;

  const ProfileStats({
    required this.favoritesCount,
    required this.followingCount,
  });
}

/// Provider for profile statistics - fetches favorites and following counts
final profileStatsProvider =
    FutureProvider.autoDispose<ProfileStats>((ref) async {
  final authState = ref.watch(authProvider);
  final user = authState.user;

  if (user == null || !authState.isAuthenticated) {
    return const ProfileStats(favoritesCount: 0, followingCount: 0);
  }

  final userId = user['id'] ?? user['uid'];
  if (userId == null) {
    return const ProfileStats(favoritesCount: 0, followingCount: 0);
  }

  try {
    // Uses GET /favorites (see [FavoritesRemoteDataSource]).
    final favEither = await ref.read(favoritesRepositoryProvider).getFavorites();
    final following =
        await ref.read(userApiProvider).getFollowingStores(userId);
    final favoritesCount = favEither.fold((_) => 0, (list) => list.length);

    return ProfileStats(
      favoritesCount: favoritesCount,
      followingCount: following.length,
    );
  } catch (e) {
    debugPrint('Error fetching profile stats: $e');
    return const ProfileStats(favoritesCount: 0, followingCount: 0);
  }
});

/// Provider for updating user profile
final updateProfileProvider = FutureProvider.family
    .autoDispose<bool, Map<String, dynamic>>((ref, updateData) async {
  final authState = ref.read(authProvider);
  final user = authState.user;

  if (user == null) return false;

  final userId = user['id'] ?? user['uid'];
  if (userId == null) return false;

  final api = ref.read(apiClientProvider);
  try {
    final response = await api.put('/users/$userId', data: {
      if (updateData['name'] != null) 'name': updateData['name'],
      if (updateData['phone'] != null) 'phone': updateData['phone'],
    });

    if (response.data['success'] == true) {
      // Update auth state with new data
      ref.read(authProvider.notifier).updateUser({
        ...user,
        ...updateData,
      });
      return true;
    }
    return false;
  } catch (e) {
    debugPrint('Error updating profile: $e');
    return false;
  }
});
