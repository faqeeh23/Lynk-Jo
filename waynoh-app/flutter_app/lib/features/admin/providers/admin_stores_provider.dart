// lib/features/admin/providers/admin_stores_provider.dart
// Depends only on [AdminRepository].

import 'package:flutter/foundation.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../presentation/providers/admin_repository_provider.dart';

// ── State ──

class AdminStoresState {
  final List<Map<String, dynamic>> stores;
  final bool isLoading;
  final String? error;

  const AdminStoresState({
    this.stores = const [],
    this.isLoading = false,
    this.error,
  });

  AdminStoresState copyWith({
    List<Map<String, dynamic>>? stores,
    bool? isLoading,
    String? error,
  }) {
    return AdminStoresState(
      stores: stores ?? this.stores,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

// ── Notifier ──

class AdminStoresNotifier extends Notifier<AdminStoresState> {
  @override
  AdminStoresState build() => const AdminStoresState();

  Future<void> fetchStores() async {
    state = state.copyWith(isLoading: true, error: null);
    final result = await ref.read(adminRepositoryProvider).getAdminStores();
    result.fold(
      (failure) {
        debugPrint('❌ fetchStores: ${failure.message}');
        state = state.copyWith(isLoading: false, error: failure.message);
      },
      (stores) => state = state.copyWith(stores: stores, isLoading: false),
    );
  }

  Future<bool> addStore({
    required String name,
    required String email,
    required String password,
    required String package,
  }) async {
    final result = await ref
        .read(adminRepositoryProvider)
        .createAdminStore(name: name, email: email, password: password, package: package);
    return result.fold(
      (failure) {
        state = state.copyWith(error: failure.message);
        return false;
      },
      (r) async {
        if (r['success'] == true) {
          await fetchStores();
          return true;
        }
        return false;
      },
    );
  }

  Future<bool> updatePackage({
    required String storeId,
    required String newPackage,
  }) async {
    final result = await ref
        .read(adminRepositoryProvider)
        .updatePackage(storeId: storeId, package: newPackage);
    return result.fold(
      (failure) {
        debugPrint('❌ updatePackage: ${failure.message}');
        return false;
      },
      (r) {
        if (r['success'] == true) {
          final updated = state.stores.map((s) {
            if (s['id'] == storeId) {
              return {...s, 'package': newPackage.toLowerCase()};
            }
            return s;
          }).toList();
          state = state.copyWith(stores: updated);
          return true;
        }
        return false;
      },
    );
  }

  /// Create store with logo/banner media (image bytes).
  Future<bool> addStoreWithMedia({
    required Map<String, dynamic> fields,
    Uint8List? logoBytes,
    String? logoName,
    Uint8List? bannerBytes,
    String? bannerName,
  }) async {
    final result = await ref.read(adminRepositoryProvider).createStoreWithMedia(
          fields: fields,
          logoBytes: logoBytes,
          logoName: logoName,
          bannerBytes: bannerBytes,
          bannerName: bannerName,
        );
    return result.fold(
      (failure) {
        state = state.copyWith(error: failure.message);
        return false;
      },
      (_) async {
        await fetchStores();
        return true;
      },
    );
  }
}

// ── Provider ──

final adminStoresProvider =
    NotifierProvider<AdminStoresNotifier, AdminStoresState>(
        AdminStoresNotifier.new);
