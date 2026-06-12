// lib/features/admin/providers/admin_misc_providers.dart
// Providers for coupon/compensation, subscriptions, audit log, and store approvals.
// All depend only on [AdminRepository] — no direct Dio/ApiClient imports.

import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../presentation/providers/admin_repository_provider.dart';

// ── Coupon / Compensation ─────────────────────────────────────────────────────

final couponCompensationsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final result =
      await ref.read(adminRepositoryProvider).getCouponCompensations();
  return result.fold((f) => throw Exception(f.message), (v) => v);
});

class CouponCompensationNotifier extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncValue.data(null);

  Future<void> update(String id, Map<String, dynamic> data) async {
    state = const AsyncValue.loading();
    final result =
        await ref.read(adminRepositoryProvider).updateCouponCompensation(id, data);
    result.fold(
      (f) => state = AsyncValue.error(f.message, StackTrace.current),
      (_) {
        state = const AsyncValue.data(null);
        ref.invalidate(couponCompensationsProvider);
      },
    );
  }
}

final couponCompensationNotifierProvider =
    NotifierProvider<CouponCompensationNotifier, AsyncValue<void>>(
        CouponCompensationNotifier.new);

// ── Subscriptions ─────────────────────────────────────────────────────────────

final subscriptionStoresProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final result =
      await ref.read(adminRepositoryProvider).getSubscriptionStores();
  return result.fold((f) => throw Exception(f.message), (v) => v);
});

class SubscriptionUpdateNotifier extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncValue.data(null);

  Future<void> updateStore(
      String storeId, Map<String, dynamic> data) async {
    state = const AsyncValue.loading();
    final result = await ref
        .read(adminRepositoryProvider)
        .updateStoreSubscription(storeId, data);
    result.fold(
      (f) => state = AsyncValue.error(f.message, StackTrace.current),
      (_) {
        state = const AsyncValue.data(null);
        ref.invalidate(subscriptionStoresProvider);
      },
    );
  }
}

final subscriptionUpdateProvider =
    NotifierProvider<SubscriptionUpdateNotifier, AsyncValue<void>>(
        SubscriptionUpdateNotifier.new);

// ── Audit Log ─────────────────────────────────────────────────────────────────

final auditLogProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final result = await ref.read(adminRepositoryProvider).getAuditLog();
  return result.fold((f) => throw Exception(f.message), (v) => v);
});

// ── Store Approvals ───────────────────────────────────────────────────────────

final pendingStoresProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final result = await ref.read(adminRepositoryProvider).getPendingStores();
  return result.fold((f) => throw Exception(f.message), (v) => v);
});

class StoreApprovalNotifier extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncValue.data(null);

  Future<void> approve(String storeId) async {
    state = const AsyncValue.loading();
    final result =
        await ref.read(adminRepositoryProvider).approveStore(storeId);
    result.fold(
      (f) => state = AsyncValue.error(f.message, StackTrace.current),
      (_) {
        state = const AsyncValue.data(null);
        ref.invalidate(pendingStoresProvider);
      },
    );
  }

  Future<void> reject(String storeId) async {
    state = const AsyncValue.loading();
    final result =
        await ref.read(adminRepositoryProvider).rejectStore(storeId);
    result.fold(
      (f) => state = AsyncValue.error(f.message, StackTrace.current),
      (_) {
        state = const AsyncValue.data(null);
        ref.invalidate(pendingStoresProvider);
      },
    );
  }
}

final storeApprovalProvider =
    NotifierProvider<StoreApprovalNotifier, AsyncValue<void>>(
        StoreApprovalNotifier.new);

// ── Store KPI (per-store dashboard) ──────────────────────────────────────────

final storeKpiProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>((ref, storeId) async {
  final result =
      await ref.read(adminRepositoryProvider).getStoreKpi(storeId);
  return result.fold((f) => throw Exception(f.message), (v) => v);
});
