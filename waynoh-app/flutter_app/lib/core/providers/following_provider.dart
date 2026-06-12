// lib/core/providers/following_provider.dart
// Riverpod Provider for Store Following with Optimistic UI.
// Depends only on [StoreRepository] — no direct Dio or ApiClient imports.

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../providers/repository_providers.dart';
import 'auth_provider.dart';

class FollowingNotifier extends Notifier<Map<String, bool>> {
  @override
  Map<String, bool> build() => {};

  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;

  /// Track recent toggle timestamps to avoid stale server reads
  /// overriding correct optimistic state.
  final Map<String, DateTime> _recentToggles = {};

  static const _toggleDebounceWindow = Duration(seconds: 10);

  String? _getUserId() {
    final firebaseUser = _firebaseAuth.currentUser;
    if (firebaseUser != null) return firebaseUser.uid;
    final user = ref.read(authProvider).user;
    return user?['id'] ?? user?['uid'];
  }

  // ── Toggle Follow ──────────────────────────────────────────────────────

  Future<void> toggleFollow(String storeId, {String? storeName}) async {
    final currentState = state[storeId] ?? false;
    final desiredState = !currentState;
    final previousState = Map<String, bool>.from(state);

    // Optimistic update
    state = Map<String, bool>.from(state)..[storeId] = desiredState;
    _recentToggles[storeId] = DateTime.now();

    try {
      final userId = _getUserId();
      if (userId == null || userId.isEmpty) {
        throw Exception('User not authenticated');
      }

      final action = desiredState ? 'follow' : 'unfollow';
      debugPrint('🔄 [toggleFollow] $action for User: $userId, Store: $storeId');

      final result = await ref.read(storeRepositoryProvider).toggleFollow(
        storeId,
        userId: userId,
        action: action,
      );

      result.fold(
        (failure) {
          debugPrint('❌ [toggleFollow] Error: ${failure.message}');
          state = previousState;
          _recentToggles.remove(storeId);
        },
        (data) {
          final serverFollowing = data['following'] ?? desiredState;
          state = Map<String, bool>.from(state)..[storeId] = serverFollowing;
          _recentToggles[storeId] = DateTime.now();

          debugPrint('✅ [toggleFollow] Done — server: following=$serverFollowing');

          // Background verification — don't block UI
          Future.delayed(const Duration(seconds: 3), () async {
            final verifyResult = await ref
                .read(storeRepositoryProvider)
                .checkIsFollowing(storeId, userId);
            verifyResult.fold(
              (_) {},
              (verified) {
                if (verified != serverFollowing) {
                  debugPrint(
                      '⚠️ [toggleFollow] VERIFICATION MISMATCH! expected $serverFollowing got $verified');
                  state = Map<String, bool>.from(state)..[storeId] = verified;
                } else {
                  debugPrint('✅ [toggleFollow] Verified: is_following=$verified');
                }
                _recentToggles.remove(storeId);
              },
            );
          });
        },
      );
    } catch (e) {
      debugPrint('❌ [toggleFollow] Exception: $e');
      state = previousState;
      _recentToggles.remove(storeId);
      rethrow;
    }
  }

  // ── Check Follow Status ────────────────────────────────────────────────

  Future<void> checkFollowStatus(String storeId) async {
    final lastToggle = _recentToggles[storeId];
    if (lastToggle != null &&
        DateTime.now().difference(lastToggle) < _toggleDebounceWindow) {
      debugPrint(
          '🛡️ [checkFollowStatus] Skipping — recently toggled $storeId, trusting local: ${state[storeId]}');
      return;
    }

    try {
      final userId = _getUserId();
      if (userId == null || userId.isEmpty) {
        debugPrint('❌ [checkFollowStatus] User ID is null — keeping state');
        return;
      }

      final result = await ref
          .read(storeRepositoryProvider)
          .checkIsFollowing(storeId, userId);

      result.fold(
        (_) {},
        (isFollowing) {
          if (state[storeId] != isFollowing) {
            state = Map<String, bool>.from(state)..[storeId] = isFollowing;
          }
        },
      );
    } catch (e) {
      debugPrint('❌ [checkFollowStatus] Error: $e');
    }
  }

  // ── Batch Set ──────────────────────────────────────────────────────────

  void setFollowingBatch(List<String> storeIds) {
    final updated = Map<String, bool>.from(state);
    for (final id in storeIds) {
      updated[id] = true;
    }
    state = updated;
  }

  bool isFollowing(String storeId) => state[storeId] ?? false;
}

final followingProvider =
    NotifierProvider<FollowingNotifier, Map<String, bool>>(
        FollowingNotifier.new);

final isFollowingProvider = Provider.family<bool, String>((ref, storeId) {
  final following = ref.watch(followingProvider);
  return following[storeId] ?? false;
});
