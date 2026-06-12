// lib/features/admin/providers/dashboard_stats_provider.dart
// Admin KPI / dashboard stats — depends only on [AdminRepository].

import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../presentation/providers/admin_repository_provider.dart';

// ── State ──

class AdminDashboardStats {
  final Map<String, dynamic>? kpi;
  final Map<String, dynamic>? revenueData;
  final List<dynamic> topProducts;
  final List<dynamic> orderDist;
  final bool isLoading;
  final String? error;

  const AdminDashboardStats({
    this.kpi,
    this.revenueData,
    this.topProducts = const [],
    this.orderDist = const [],
    this.isLoading = false,
    this.error,
  });

  // ── Convenience getters pulled from kpi map ─────────────────────────
  static int _intFromKpi(Map<String, dynamic>? map, List<String> keys) {
    if (map == null) return 0;
    for (final k in keys) {
      final v = map[k];
      if (v == null) continue;
      if (v is int) return v;
      if (v is num) return v.toInt();
    }
    return 0;
  }

  int get bannersCount => _intFromKpi(
      kpi, ['banners_count', 'bannersCount', 'total_banners', 'totalBanners']);
  int get storesCount => _intFromKpi(
      kpi, ['stores_count', 'storesCount', 'total_stores', 'totalStores']);
  int get pendingRequests => _intFromKpi(
      kpi, ['pending_requests', 'pendingRequests']);

  AdminDashboardStats copyWith({
    Map<String, dynamic>? kpi,
    Map<String, dynamic>? revenueData,
    List<dynamic>? topProducts,
    List<dynamic>? orderDist,
    bool? isLoading,
    String? error,
  }) {
    return AdminDashboardStats(
      kpi: kpi ?? this.kpi,
      revenueData: revenueData ?? this.revenueData,
      topProducts: topProducts ?? this.topProducts,
      orderDist: orderDist ?? this.orderDist,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

// ── Notifier ──

class AdminDashboardStatsNotifier extends Notifier<AdminDashboardStats> {
  @override
  AdminDashboardStats build() {
    _fetchAll();
    return const AdminDashboardStats(isLoading: true);
  }

  Future<void> _fetchAll() async {
    final repo = ref.read(adminRepositoryProvider);

    final kpiResult = await repo.getKpi();
    kpiResult.fold(
      (f) => state = state.copyWith(error: f.message, isLoading: false),
      (kpi) => state = state.copyWith(kpi: kpi),
    );

    final revResult = await repo.getRevenueStats(days: 14);
    revResult.fold(
      (_) {},
      (rev) => state = state.copyWith(revenueData: rev),
    );

    final tpResult = await repo.getTopProducts(limit: 5);
    tpResult.fold(
      (_) {},
      (tp) => state = state.copyWith(topProducts: tp),
    );

    final odResult = await repo.getOrderStatusDistribution();
    odResult.fold(
      (_) {},
      (od) => state = state.copyWith(orderDist: od, isLoading: false),
    );
  }

  Future<void> refresh() async {
    state = const AdminDashboardStats(isLoading: true);
    await _fetchAll();
  }
}

final adminDashboardStatsProvider =
    NotifierProvider<AdminDashboardStatsNotifier, AdminDashboardStats>(
        AdminDashboardStatsNotifier.new);

/// [FutureProvider] variant for [admin_dashboard_screen.dart] which uses
/// [AsyncValue.when] / [.future] patterns.
final dashboardStatsProvider =
    FutureProvider.autoDispose<AdminDashboardStats>((ref) async {
  await ref.read(adminDashboardStatsProvider.notifier).refresh();
  return ref.read(adminDashboardStatsProvider);
});
