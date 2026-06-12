// lib/core/providers/auth_provider.dart
// Presentation-layer auth state management.
//
// This file depends ONLY on:
//   - [AuthRepository] (domain interface)
//   - [firebase_auth] for the authStateChanges stream (presentation concern)
// It no longer imports google_sign_in, sign_in_with_apple, Dio, or UserApi.

import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/foundation.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/user_model.dart';
import '../../features/auth/presentation/providers/auth_repository_provider.dart';
import 'token_cache_provider.dart';

export '../../features/auth/domain/repositories/auth_repository.dart';

// ── Infrastructure providers (kept here for backward compat) ────────────

/// Provider for Firebase Auth instance
final firebaseAuthProvider = Provider<fb.FirebaseAuth>((ref) {
  return fb.FirebaseAuth.instance;
});

/// Stream provider for Firebase auth state changes
final authStateChangesProvider = StreamProvider<fb.User?>((ref) {
  return ref.watch(firebaseAuthProvider).authStateChanges();
});

// ── Auth State ──────────────────────────────────────────────────────────

enum AuthStatus {
  initial,
  authenticating,
  authenticated,
  unauthenticated,
  error,
}

class AuthState {
  final AuthStatus status;
  final String? error;
  final Map<String, dynamic>? user;

  const AuthState({
    this.status = AuthStatus.initial,
    this.error,
    this.user,
  });

  bool get isAuthenticated => status == AuthStatus.authenticated;
  bool get isLoading =>
      status == AuthStatus.authenticating || status == AuthStatus.initial;
  bool get hasError => error != null;
  bool get isGuest => isAuthenticated && (user?['isGuest'] == true);

  AuthState copyWith({
    AuthStatus? status,
    String? error,
    Map<String, dynamic>? user,
    bool clearError = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      error: clearError ? null : (error ?? this.error),
      user: user ?? this.user,
    );
  }

  String getGreeting() {
    final city = user?['city'];
    if (city == 'Irbid' || city == 'إربد') return "أهلاً بنشمي عروس الشمال! 🌿";
    if (city == 'Amman' || city == 'عمان') return "يا هلا بقلب الأردن! ❤️";
    if (city == 'Zarqa' || city == 'الزرقاء') return "حي الله النشامى! 🫡";
    if (city == 'Aqaba' || city == 'العقبة') return "يا هلا بأهل البحر! 🌊";
    return "يا هلا ومرحباً! 👋";
  }

  String get currency => "د.أ";
}

// ── AuthNotifier ────────────────────────────────────────────────────────

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);

class AuthNotifier extends Notifier<AuthState> {
  StreamSubscription<fb.User?>? _authSubscription;

  @override
  AuthState build() {
    _init();
    ref.onDispose(() => _authSubscription?.cancel());
    return const AuthState(status: AuthStatus.initial);
  }

  void _init() {
    _authSubscription =
        ref.read(firebaseAuthProvider).authStateChanges().listen(
      (fbUser) async {
        if (fbUser == null) {
          state = const AuthState(status: AuthStatus.unauthenticated);
        } else {
          await _loadUserProfile(fbUser);
        }
      },
      onError: (Object error) {
        state = state.copyWith(
          status: AuthStatus.error,
          error: error.toString(),
        );
      },
    );
  }

  Future<void> _loadUserProfile(fb.User fbUser) async {
    final repo = ref.read(authRepositoryProvider);
    final result = await repo.getUserProfile(fbUser.uid);

    result.fold(
      (failure) {
        // Fall back to Firebase data if backend is unreachable.
        debugPrint("AUTH SYNC FAILED: ${failure.message}");
        state = state.copyWith(
          status: AuthStatus.authenticated,
          user: {
            'id': fbUser.uid,
            'uid': fbUser.uid,
            'email': fbUser.email ?? '',
            'name': fbUser.displayName ?? 'User',
            'displayName': fbUser.displayName,
            'photoURL': fbUser.photoURL,
            'role': 'user',
          },
          clearError: true,
        );
      },
      (user) async {
        Map<String, dynamic> userData;
        if (user != null) {
          userData = user.toJson();
        } else {
          // User exists in Firebase but not in our backend — sync them.
          await repo.syncUser(
            uid: fbUser.uid,
            name: fbUser.displayName ?? 'User',
            email: fbUser.email ?? '',
          );
          final synced = await repo.getUserProfile(fbUser.uid);
          final syncedUser = synced.getOrElse((_) => null);
          userData = syncedUser?.toJson() ?? {
            'id': fbUser.uid,
            'uid': fbUser.uid,
            'email': fbUser.email ?? '',
            'name': fbUser.displayName ?? 'User',
            'displayName': fbUser.displayName,
            'photoURL': fbUser.photoURL,
          };
        }
        state = state.copyWith(
          status: AuthStatus.authenticated,
          user: userData,
          clearError: true,
        );
      },
    );
  }

  Future<void> login(String email, String password) async {
    state = state.copyWith(status: AuthStatus.authenticating, clearError: true);
    final result =
        await ref.read(authRepositoryProvider).signInWithEmail(email, password);
    result.fold(
      (failure) => state = state.copyWith(
          status: AuthStatus.error, error: failure.message),
      (_) {/* authStateChanges listener handles the rest */},
    );
  }

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
    String? city,
  }) async {
    state = state.copyWith(status: AuthStatus.authenticating, clearError: true);
    final result = await ref.read(authRepositoryProvider).signUp(
          name: name,
          email: email,
          password: password,
          city: city,
        );
    result.fold(
      (failure) => state = state.copyWith(
          status: AuthStatus.error, error: failure.message),
      (_) {/* authStateChanges listener handles the rest */},
    );
  }

  /// Signup alias for backward compatibility
  Future<void> signup(String name, String email, String password) async {
    await signUp(name: name, email: email, password: password);
  }

  Future<void> logout() async {
    state = state.copyWith(status: AuthStatus.authenticating);
    ref.read(tokenCacheProvider.notifier).clearToken();
    final result = await ref.read(authRepositoryProvider).logout();
    result.fold(
      (_) {
        // Even if backend logout fails, clear local state.
        state = const AuthState(status: AuthStatus.unauthenticated);
      },
      (_) => state = const AuthState(status: AuthStatus.unauthenticated),
    );
  }

  Future<void> deleteAccount() async {
    final userId = state.user?['uid'] ?? state.user?['id'];
    if (userId == null) return;

    state = state.copyWith(status: AuthStatus.authenticating);
    ref.read(tokenCacheProvider.notifier).clearToken();
    final result =
        await ref.read(authRepositoryProvider).deleteAccount(userId);
    result.fold(
      (failure) => state =
          state.copyWith(status: AuthStatus.error, error: failure.message),
      (_) => state = const AuthState(status: AuthStatus.unauthenticated),
    );
  }

  Future<void> signInWithGoogle() async {
    state = state.copyWith(status: AuthStatus.authenticating, clearError: true);
    final result =
        await ref.read(authRepositoryProvider).signInWithGoogle();
    result.fold(
      (failure) {
        if (failure.message.isEmpty) {
          state = const AuthState(status: AuthStatus.unauthenticated);
        } else {
          state = state.copyWith(
              status: AuthStatus.error, error: failure.message);
        }
      },
      (_) {/* authStateChanges handles the rest */},
    );
  }

  Future<void> signInWithApple() async {
    state = state.copyWith(status: AuthStatus.authenticating, clearError: true);
    final result =
        await ref.read(authRepositoryProvider).signInWithApple();
    result.fold(
      (failure) {
        // Cancelled — go back to unauthenticated quietly
        if (failure.message.isEmpty) {
          state = const AuthState(status: AuthStatus.unauthenticated);
        } else {
          state = state.copyWith(
              status: AuthStatus.error, error: failure.message);
        }
      },
      (_) {/* authStateChanges handles the rest */},
    );
  }

  Future<void> signInAsGuest() async {
    state = state.copyWith(status: AuthStatus.authenticating, clearError: true);
    final result =
        await ref.read(authRepositoryProvider).signInAsGuest();
    result.fold(
      (failure) => state = state.copyWith(
          status: AuthStatus.error, error: 'فشل التصفح كضيف'),
      (_) {
        final fbUser = ref.read(firebaseAuthProvider).currentUser;
        if (fbUser == null) {
          state = state.copyWith(
              status: AuthStatus.error, error: 'فشل التصفح كضيف');
          return;
        }
        state = AuthState(
          status: AuthStatus.authenticated,
          user: {
            'uid': fbUser.uid,
            'id': fbUser.uid,
            'name': 'ضيف',
            'email': '',
            'isGuest': true,
          },
        );
      },
    );
  }

  Future<void> updateProfile({String? name, String? phone}) async {
    final currentUser = state.user;
    if (currentUser == null) return;
    state = state.copyWith(status: AuthStatus.authenticating);
    final userId = currentUser['id'] ?? currentUser['uid'];
    final result = await ref
        .read(authRepositoryProvider)
        .updateProfile(userId, name: name, phone: phone);
    result.fold(
      (failure) => state = state.copyWith(
          status: AuthStatus.error, error: failure.message),
      (_) async {
        final fbUser = ref.read(firebaseAuthProvider).currentUser;
        if (fbUser != null) await _loadUserProfile(fbUser);
      },
    );
  }

  Future<void> sendPasswordReset(String email) async {
    await ref.read(authRepositoryProvider).sendPasswordReset(email);
  }

  void clearError() => state = state.copyWith(clearError: true);

  void setError(String message) =>
      state = state.copyWith(status: AuthStatus.error, error: message);

  void updateUser(Map<String, dynamic> userData) =>
      state = state.copyWith(user: userData);
}

// ── Derived providers (backward-compatible) ─────────────────────────────

final currentUserProvider = Provider<User?>((ref) {
  final authState = ref.watch(authProvider);
  if (!authState.isAuthenticated || authState.user == null) return null;
  final u = authState.user!;
  return User(
    uid: u['uid']?.toString() ?? u['id']?.toString() ?? '',
    email: u['email']?.toString() ?? '',
    name: u['name']?.toString() ?? u['displayName']?.toString(),
    photoUrl: u['photoURL']?.toString() ?? u['photo_url']?.toString(),
    phone: u['phone']?.toString(),
    role: u['role']?.toString() ?? u['position']?.toString() ?? 'user',
  );
});

final isLoggedInProvider = Provider<bool>((ref) {
  return ref.watch(authProvider).isAuthenticated;
});

final isMerchantProvider = Provider<bool>((ref) {
  final user = ref.watch(authProvider).user;
  if (user == null) return false;
  return user['role'] == 'store' || user['position'] == 'store';
});

final currentStoreIdProvider = Provider<String?>((ref) {
  final user = ref.watch(authProvider).user;
  if (user == null) return null;
  return user['storeId'] ?? user['store_id'];
});
