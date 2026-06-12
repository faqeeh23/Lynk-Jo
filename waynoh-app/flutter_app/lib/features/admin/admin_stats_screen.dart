import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/theme/app_colors.dart';
import '../admin/widgets/store_pie_chart.dart';
import '../admin/providers/store_stats_provider.dart';
import '../admin/models/store_stats.dart';
import '../admin/providers/dashboard_stats_provider.dart';
import 'presentation/providers/admin_repository_provider.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class AdminStatsScreen extends HookConsumerWidget {
  const AdminStatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(storeStatsProvider);
    final dashStats = ref.watch(adminDashboardStatsProvider);

    // Map dashboard stats to local state variables for minimal UI changes
    final kpi = dashStats.kpi;
    final kpiLoading = dashStats.isLoading;
    final revenueData = dashStats.revenueData;
    final topProducts = dashStats.topProducts;
    final orderDist = dashStats.orderDist;
    final exportLoading = useState(false);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.backgroundColor,
        body: Stack(
          children: [
            // 1. Background Mesh Gradient
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFFF3F4F6),
                      Color(0xFFE5E7EB),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              top: -100,
              left: -50,
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF8B5CF6).withValues(alpha: 0.05),
                ),
              ),
            ),
            Positioned(
              bottom: -50,
              right: -50,
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primaryColor.withValues(alpha: 0.05),
                ),
              ),
            ),

            // 2. Content
            SafeArea(
              child: Column(
                children: [
                  _buildHeader(
                    context,
                    exportLoading,
                    (type) async {
                      exportLoading.value = true;
                      try {
                        final result = await ref
                            .read(adminRepositoryProvider)
                            .exportData(type);
                        if (context.mounted) {
                          result.fold(
                            (f) => ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('فشل التصدير: ${f.message}',
                                    style: GoogleFonts.cairo()),
                                backgroundColor: AppColors.errorColor,
                              ),
                            ),
                            (_) => ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('تم تصدير $type بنجاح',
                                    style: GoogleFonts.cairo()),
                                backgroundColor: AppColors.successColor,
                              ),
                            ),
                          );
                        }
                      } finally {
                        exportLoading.value = false;
                      }
                    },
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 80),
                      physics: const BouncingScrollPhysics(),
                      children: [
                        // KPI Dashboard Section
                        if (!kpiLoading && kpi != null) ...[
                          _KpiGrid(kpi: kpi),
                          SizedBox(height: 24.h),
                        ],
                        if (kpiLoading)
                          Padding(
                            padding: EdgeInsets.symmetric(vertical: 20.h),
                            child: const Center(
                              child: CircularProgressIndicator(),
                            ),
                          ),

                        // F9: Revenue chart (last 14 days)
                        if (revenueData != null) ...[
                          _RevenueChart(data: revenueData),
                          SizedBox(height: 24.h),
                        ],

                        // F9: Top products
                        if (topProducts.isNotEmpty) ...[
                          _TopProductsList(products: topProducts),
                          SizedBox(height: 24.h),
                        ],

                        // F9: Order status distribution
                        if (orderDist.isNotEmpty) ...[
                          _OrderDistSection(distribution: orderDist),
                          SizedBox(height: 24.h),
                        ],

                        // Per-store stats
                        ...statsAsync.when(
                          data: (stores) => stores.isEmpty
                              ? [_EmptyState()]
                              : stores
                                  .map((store) =>
                                      _PremiumStoreStatsCard(store: store))
                                  .toList(),
                          loading: () => [
                            const Center(child: CircularProgressIndicator()),
                          ],
                          error: (error, stack) => [
                            _ErrorState(
                                message: error.toString(),
                                onRetry: () => ref.refresh(storeStatsProvider)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    ValueNotifier<bool> exportLoading,
    Future<void> Function(String) onExport,
  ) {
    return Padding(
      padding: EdgeInsets.all(20.w),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: IconButton(
              icon: const HeroIcon(HeroIcons.arrowRight, size: 20),
              color: AppColors.neutral800,
              onPressed: () => context.pop(),
            ),
          ),
          SizedBox(width: 16.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'إحصائيات المتاجر',
                  style: GoogleFonts.cairo(
                    fontSize: 20.sp,
                    fontWeight: FontWeight.w900,
                    color: AppColors.neutral900,
                  ),
                ),
                Text(
                  'تحليل أداء المتاجر والطلبات',
                  style: GoogleFonts.cairo(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w500,
                    color: AppColors.neutral500,
                  ),
                ),
              ],
            ),
          ),
          // F10: Export menu
          PopupMenuButton<String>(
            icon: exportLoading.value
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primaryColor,
                    ),
                  )
                : const HeroIcon(HeroIcons.arrowDownTray, size: 22),
            tooltip: 'تصدير',
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.r)),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'orders',
                child: Text('تصدير الطلبات (CSV)', style: GoogleFonts.cairo()),
              ),
              PopupMenuItem(
                value: 'products',
                child: Text('تصدير المنتجات (CSV)', style: GoogleFonts.cairo()),
              ),
            ],
            onSelected: onExport,
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// KPI DASHBOARD GRID
// ═══════════════════════════════════════════════════════════════════════

class _KpiGrid extends StatelessWidget {
  final Map<String, dynamic> kpi;
  const _KpiGrid({required this.kpi});

  @override
  Widget build(BuildContext context) {
    final items = [
      _KpiItem('الطلبات', '${kpi['total_orders'] ?? 0}', HeroIcons.shoppingBag,
          const Color(0xFF3B82F6)),
      _KpiItem('المستخدمين', '${kpi['total_users'] ?? 0}', HeroIcons.users,
          const Color(0xFF8B5CF6)),
      _KpiItem('المتاجر', '${kpi['total_stores'] ?? 0}',
          HeroIcons.buildingStorefront, const Color(0xFF22C55E)),
      _KpiItem('المنتجات', '${kpi['total_products'] ?? 0}', HeroIcons.cube,
          const Color(0xFFF59E0B)),
      _KpiItem('الإيرادات', '${kpi['total_revenue'] ?? 0} د.أ',
          HeroIcons.currencyDollar, const Color(0xFF10B981)),
      _KpiItem('طلبات معلقة', '${kpi['pending_orders'] ?? 0}', HeroIcons.clock,
          const Color(0xFFEF4444)),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'مؤشرات الأداء',
          style: GoogleFonts.cairo(
            fontSize: 18.sp,
            fontWeight: FontWeight.w800,
            color: AppColors.neutral900,
          ),
        ),
        SizedBox(height: 12.h),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12.w,
            mainAxisSpacing: 12.h,
            childAspectRatio: 1.45,
          ),
          itemCount: items.length,
          itemBuilder: (ctx, i) {
            final item = items[i];
            return Container(
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16.r),
                boxShadow: [
                  BoxShadow(
                    color: item.color.withValues(alpha: 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: EdgeInsets.all(5.w),
                    decoration: BoxDecoration(
                      color: item.color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: HeroIcon(item.icon, size: 14, color: item.color),
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    item.value,
                    style: GoogleFonts.cairo(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w800,
                      color: AppColors.neutral900,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    item.label,
                    style: GoogleFonts.cairo(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w500,
                      color: AppColors.neutral500,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _KpiItem {
  final String label;
  final String value;
  final HeroIcons icon;
  final Color color;
  const _KpiItem(this.label, this.value, this.icon, this.color);
}

// ═══════════════════════════════════════════════════════════════════════
// PREMIUM STORE STATS CARD
// ═══════════════════════════════════════════════════════════════════════

class _PremiumStoreStatsCard extends StatelessWidget {
  final StoreStats store;

  const _PremiumStoreStatsCard({required this.store});

  @override
  Widget build(BuildContext context) {
    final totalOrders = store.totalOrders;
    final successfulOrders = store.successfulOrders;
    final failedOrders = store.failedOrders;
    final successRate = store.successRate;

    return Container(
      margin: EdgeInsets.only(bottom: 16.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
        ),
        child: ExpansionTile(
          tilePadding: EdgeInsets.all(20.w),
          childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
          collapsedShape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
          title: Row(
            children: [
              // Logo or Icon
              if (store.storeLogo != null && store.storeLogo!.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(16.r),
                  child: CachedNetworkImage(
                    imageUrl: store.storeLogo!,
                    width: 50,
                    height: 50,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      width: 50,
                      height: 50,
                      color: AppColors.primary50,
                      child: const Icon(Icons.store,
                          color: AppColors.primaryColor),
                    ),
                    errorWidget: (context, url, error) => Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16.r),
                        color: AppColors.primary50,
                        border: Border.all(
                            color:
                                AppColors.primaryColor.withValues(alpha: 0.1)),
                      ),
                      child: const Icon(
                        Icons.store,
                        color: AppColors.primaryColor,
                        size: 28,
                      ),
                    ),
                  ),
                )
              else
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16.r),
                    color: AppColors.primary50,
                    border: Border.all(
                        color: AppColors.primaryColor.withValues(alpha: 0.1)),
                  ),
                  child: const Icon(
                    Icons.store,
                    color: AppColors.primaryColor,
                    size: 28,
                  ),
                ),
              SizedBox(width: 16.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      store.storeName,
                      style: GoogleFonts.cairo(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.bold,
                        color: AppColors.neutral900,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Row(
                      children: [
                        Text(
                          'المنتجات: ${store.totalProducts}',
                          style: GoogleFonts.cairo(
                            fontSize: 12.sp,
                            color: AppColors.neutral500,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const Text(' • '),
                        Text(
                          'الطلبات: $totalOrders',
                          style: GoogleFonts.cairo(
                            fontSize: 12.sp,
                            color: AppColors.neutral500,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Success Rate Badge
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 12.w,
                  vertical: 6.h,
                ),
                decoration: BoxDecoration(
                  color: _getSuccessColor(successRate).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Text(
                  '${successRate.toStringAsFixed(0)}%',
                  style: GoogleFonts.cairo(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.bold,
                    color: _getSuccessColor(successRate),
                  ),
                ),
              ),
            ],
          ),
          children: [
            const Divider(height: 1),
            SizedBox(height: 20.h),
            // Stats Cards Row
            Row(
              children: [
                Expanded(
                  child: _MiniStatItem(
                    title: 'إجمالي',
                    value: totalOrders.toString(),
                    icon: HeroIcons.shoppingBag,
                    color: Colors.blue,
                    bgColor: Colors.blue.withValues(alpha: 0.1),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: _MiniStatItem(
                    title: 'ناجحة',
                    value: successfulOrders.toString(),
                    icon: HeroIcons.checkCircle,
                    color: Colors.green,
                    bgColor: Colors.green.withValues(alpha: 0.1),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: _MiniStatItem(
                    title: 'فاشلة',
                    value: failedOrders.toString(),
                    icon: HeroIcons.xCircle,
                    color: Colors.red,
                    bgColor: Colors.red.withValues(alpha: 0.1),
                  ),
                ),
              ],
            ),

            SizedBox(height: 24.h),

            // Pie Chart
            if (totalOrders > 0) ...[
              Row(
                children: [
                  const HeroIcon(HeroIcons.chartPie,
                      size: 20, color: AppColors.neutral500),
                  SizedBox(width: 8.w),
                  Text(
                    'توزيع الطلبات',
                    style: GoogleFonts.cairo(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.bold,
                      color: AppColors.neutral800,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16.h),
              StorePieChart(
                successfulOrders: successfulOrders,
                failedOrders: failedOrders,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _getSuccessColor(double rate) {
    if (rate >= 90) return Colors.green;
    if (rate >= 70) return Colors.orange;
    return Colors.red;
  }
}

class _MiniStatItem extends StatelessWidget {
  final String title;
  final String value;
  final HeroIcons icon;
  final Color color;
  final Color bgColor;

  const _MiniStatItem({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Column(
        children: [
          HeroIcon(icon, color: color, size: 24),
          SizedBox(height: 8.h),
          Text(
            value,
            style: GoogleFonts.cairo(
              fontSize: 18.sp,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            title,
            style: GoogleFonts.cairo(
              fontSize: 12.sp,
              fontWeight: FontWeight.w500,
              color: color.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// EMPTY STATE
// ═══════════════════════════════════════════════════════════════════════

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(24.w),
            decoration: const BoxDecoration(
              color: AppColors.neutral100,
              shape: BoxShape.circle,
            ),
            child: const HeroIcon(
              HeroIcons.chartBar,
              size: 60,
              color: AppColors.neutral400,
            ),
          ),
          SizedBox(height: 16.h),
          Text(
            'لا توجد إحصائيات متاحة',
            style: GoogleFonts.cairo(
              fontSize: 18.sp,
              fontWeight: FontWeight.bold,
              color: AppColors.neutral600,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// ERROR STATE
// ═══════════════════════════════════════════════════════════════════════

class _ErrorState extends StatelessWidget {
  final VoidCallback onRetry;
  final String? message;

  const _ErrorState({required this.onRetry, this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const HeroIcon(HeroIcons.exclamationCircle,
                size: 60, color: AppColors.errorColor),
            SizedBox(height: 16.h),
            Text(
              'حدث خطأ في تحميل الإحصائيات',
              style: GoogleFonts.cairo(
                fontSize: 16.sp,
                color: AppColors.errorColor,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (message != null) ...[
              SizedBox(height: 8.h),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(
                  fontSize: 11.sp,
                  color: AppColors.neutral500,
                ),
              ),
            ],
            SizedBox(height: 16.h),
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryColor,
                foregroundColor: Colors.white,
              ),
              child: Text(
                'إعادة المحاولة',
                style: GoogleFonts.cairo(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// F9: REVENUE CHART (native Flutter bar chart — no fl_chart dep)
// ═══════════════════════════════════════════════════════════════════════

class _RevenueChart extends StatelessWidget {
  final Map<String, dynamic> data;
  const _RevenueChart({required this.data});

  @override
  Widget build(BuildContext context) {
    final dates = (data['dates'] as List<dynamic>?) ?? [];
    final amounts = (data['amounts'] as List<dynamic>?) ?? [];
    if (dates.isEmpty) return const SizedBox.shrink();

    final maxAmount = amounts.fold<double>(
        0.0, (prev, e) => (e as num).toDouble() > prev ? (e).toDouble() : prev);
    final maxVal = maxAmount < 1 ? 1.0 : maxAmount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'الإيرادات (آخر 14 يوم)',
          style: GoogleFonts.cairo(
            fontSize: 16.sp,
            fontWeight: FontWeight.w800,
            color: AppColors.neutral900,
          ),
        ),
        SizedBox(height: 12.h),
        Container(
          padding: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20.r),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: SizedBox(
            height: 140.h,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(dates.length, (i) {
                final val = (amounts[i] as num).toDouble();
                final fraction = val / maxVal;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 2.w),
                    child: Tooltip(
                      message: '${dates[i]}\n${val.toStringAsFixed(2)} د.أ',
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Flexible(
                            child: FractionallySizedBox(
                              heightFactor: fraction.clamp(0.02, 1.0),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: AppColors.primaryColor
                                      .withValues(alpha: 0.7 + fraction * 0.3),
                                  borderRadius: BorderRadius.vertical(
                                      top: Radius.circular(4.r)),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// F9: TOP PRODUCTS LIST
// ═══════════════════════════════════════════════════════════════════════

class _TopProductsList extends StatelessWidget {
  final List<dynamic> products;
  const _TopProductsList({required this.products});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'أكثر المنتجات مبيعاً',
          style: GoogleFonts.cairo(
            fontSize: 16.sp,
            fontWeight: FontWeight.w800,
            color: AppColors.neutral900,
          ),
        ),
        SizedBox(height: 12.h),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20.r),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: products.length,
            separatorBuilder: (_, __) =>
                const Divider(height: 1, indent: 16, endIndent: 16),
            itemBuilder: (ctx, i) {
              final p = products[i] as Map<String, dynamic>;
              final name = p['name']?.toString() ?? '—';
              final sold = p['total_sold'] ?? 0;
              final imageUrl = p['image_url']?.toString() ?? '';
              return ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8.r),
                  child: imageUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: imageUrl,
                          width: 40,
                          height: 40,
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) => const Icon(
                              Icons.inventory_2_outlined,
                              color: AppColors.neutral400),
                        )
                      : const Icon(Icons.inventory_2_outlined,
                          color: AppColors.neutral400),
                ),
                title: Text(
                  '${i + 1}. $name',
                  style: GoogleFonts.cairo(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.neutral900,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Text(
                  '$sold مبيع',
                  style: GoogleFonts.cairo(
                    fontSize: 12.sp,
                    color: AppColors.primaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// F9: ORDER STATUS DISTRIBUTION
// ═══════════════════════════════════════════════════════════════════════

class _OrderDistSection extends StatelessWidget {
  final List<dynamic> distribution;
  const _OrderDistSection({required this.distribution});

  static const _statusColors = <String, Color>{
    'delivered': Color(0xFF22C55E),
    'success': Color(0xFF22C55E),
    'completed': Color(0xFF22C55E),
    'pending': Color(0xFFF59E0B),
    'cancelled': Color(0xFFEF4444),
    'failed': Color(0xFFEF4444),
    'rejected': Color(0xFFEF4444),
    'processing': Color(0xFF3B82F6),
  };

  Color _color(String status) =>
      _statusColors[status.toLowerCase()] ?? const Color(0xFF6B7280);

  @override
  Widget build(BuildContext context) {
    final total = distribution.fold<int>(
        0, (s, e) => s + ((e as Map)['count'] as int? ?? 0));
    if (total == 0) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'توزيع حالات الطلبات',
          style: GoogleFonts.cairo(
            fontSize: 16.sp,
            fontWeight: FontWeight.w800,
            color: AppColors.neutral900,
          ),
        ),
        SizedBox(height: 12.h),
        Container(
          padding: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20.r),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: distribution.map((item) {
              final m = item as Map<String, dynamic>;
              final status = m['status']?.toString() ?? '';
              final count = (m['count'] as int?) ?? 0;
              final fraction = count / total;
              final color = _color(status);
              return Padding(
                padding: EdgeInsets.only(bottom: 8.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          status,
                          style: GoogleFonts.cairo(
                            fontSize: 12.sp,
                            color: color,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '$count (${(fraction * 100).toStringAsFixed(1)}%)',
                          style: GoogleFonts.cairo(
                            fontSize: 12.sp,
                            color: AppColors.neutral500,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 4.h),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4.r),
                      child: LinearProgressIndicator(
                        value: fraction,
                        backgroundColor: color.withValues(alpha: 0.1),
                        valueColor: AlwaysStoppedAnimation<Color>(color),
                        minHeight: 6,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}
