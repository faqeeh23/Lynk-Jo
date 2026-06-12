// lib/core/providers/token_cache_provider.dart
// In-memory token cache to avoid repeated Firebase getIdToken() calls.
// ═══════════════════════════════════════════════════════════════════════

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// In-memory cache for the Firebase Auth ID token.
///
/// We subscribe to [FirebaseAuth.idTokenChanges] only. It fires for
/// sign-in, sign-out, and token refreshes, so it covers everything
/// [authStateChanges] does — listening to both just duplicated
/// `getIdToken()` I/O on every refresh.
///
/// The subscription is cancelled on dispose (see [Ref.onDispose]) to
/// prevent leaks when the provider is recreated.
class TokenCacheNotifier extends Notifier<String?> {
  StreamSubscription<User?>? _idTokenSub;

  @override
  String? build() {
    _initTokenListener();
    ref.onDispose(() {
      _idTokenSub?.cancel();
      _idTokenSub = null;
    });
    return null;
  }

  void _initTokenListener() {
    _idTokenSub = FirebaseAuth.instance.idTokenChanges().listen(
      (user) async {
        if (user == null) {
          state = null;
          if (kDebugMode) debugPrint('🚪 Token cache cleared (logout)');
          return;
        }
        try {
          final token = await user.getIdToken();
          state = token;
          if (kDebugMode) debugPrint('🔑 Token cached in memory');
        } catch (e) {
          state = null;
          if (kDebugMode) debugPrint('❌ Failed to cache token: $e');
        }
      },
      onError: (Object e) {
        if (kDebugMode) debugPrint('❌ idTokenChanges error: $e');
      },
    );
  }

  /// Manually refresh token (called on 401 errors).
  Future<String?> refreshToken() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        if (kDebugMode) {
          debugPrint('⚠️ Cannot refresh token - user not logged in');
        }
        return null;
      }

      if (kDebugMode) debugPrint('🔄 Force refreshing token...');
      final newToken = await user.getIdToken(true);
      state = newToken;
      if (kDebugMode) debugPrint('✅ Token force-refreshed successfully');
      return newToken;
    } catch (e) {
      if (kDebugMode) debugPrint('❌ Force refresh failed: $e');
      return null;
    }
  }

  /// Clear token cache (for logout).
  void clearToken() {
    state = null;
    if (kDebugMode) debugPrint('🗑️ Token cache cleared manually');
  }
}

/// Global provider for the token cache.
final tokenCacheProvider =
    NotifierProvider<TokenCacheNotifier, String?>(TokenCacheNotifier.new);

/// Helper provider to check if the user has a valid token.
final hasValidTokenProvider = Provider<bool>((ref) {
  final token = ref.watch(tokenCacheProvider);
  return token != null && token.isNotEmpty;
});
