import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../core/providers/api_providers.dart';
import '../../core/theme/app_colors.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class MerchantReportsScreen extends HookConsumerWidget {
  final String storeId;

  const MerchantReportsScreen({super.key, required this.storeId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = useState<Map<String, dynamic>?>(null);
    final isLoading = useState(true);

    useEffect(() {
      Future<void> fetchStats() async {
        isLoading.value = true;
        final api = ref.read(merchantStatsApiProvider);
        final result = await api.getStoreStats(storeId);
        stats.value = result;
        isLoading.value = false;
      }

      fetchStats();
      return null;
    }, [storeId]);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8F9FA),
        appBar: AppBar(
          title: Text(
            'التقارير المالية',
            style: GoogleFonts.cairo(fontWeight: FontWeight.w700),
          ),
          centerTitle: true,
          backgroundColor: Colors.white,
          foregroundColor: AppColors.neutral900,
          elevation: 0,
        ),
        body: isLoading.value
            ? const Center(child: CircularProgressIndicator())
            : stats.value == null
                ? Center(
                    child: Text(
                      'لا توجد بيانات',
                      style: GoogleFonts.cairo(
                        fontSize: 16.sp,
                        color: AppColors.neutral500,
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: () async {
                      isLoading.value = true;
                      final api = ref.read(merchantStatsApiProvider);
                      final result = await api.getStoreStats(storeId);
                      stats.value = result;
                      isLoading.value = false;
                    },
                    child: ListView(
                      padding: EdgeInsets.all(16.w),
                      children: [
                        // Store Name Header
                        Text(
                          stats.value!['store_name'] ?? '',
                          style: GoogleFonts.cairo(
                            fontSize: 22.sp,
                            fontWeight: FontWeight.w800,
                            color: AppColors.neutral900,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: 20.h),

                        // Revenue Card (Hero)
                        _RevenueCard(
                          revenue:
                              (stats.value!['total_revenue'] ?? 0).toDouble(),
                          orders: stats.value!['total_orders'] ?? 0,
                        ),
                        SizedBox(height: 16.h),

                        // Stat Cards Grid
                        Row(
                          children: [
                            Expanded(
                              child: _StatCard(
                                icon: Icons.inventory_2_outlined,
                                label: 'المنتجات',
                                value: '${stats.value!['total_products'] ?? 0}',
                                color: AppColors.primary500,
                              ),
                            ),
                            SizedBox(width: 12.w),
                            Expanded(
                              child: _StatCard(
                                icon: Icons.people_outline,
                                label: 'المتابعين',
                                value: '${stats.value!['followers'] ?? 0}',
                                color: const Color(0xFF8B5CF6),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 12.h),
                        Row(
                          children: [
                            Expanded(
                              child: _StatCard(
                                icon: Icons.pending_actions_outlined,
                                label: 'بانتظار التأكيد',
                                value: '${stats.value!['pending_orders'] ?? 0}',
                                color: const Color(0xFFF59E0B),
                              ),
                            ),
                            SizedBox(width: 12.w),
                            Expanded(
                              child: _StatCard(
                                icon: Icons.check_circle_outline,
                                label: 'تم التوصيل',
                                value:
                                    '${stats.value!['delivered_orders'] ?? 0}',
                                color: AppColors.success500,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 12.h),
                        Row(
                          children: [
                            Expanded(
                              child: _StatCard(
                                icon: Icons.sync_outlined,
                                label: 'قيد التجهيز',
                                value:
                                    '${stats.value!['confirmed_orders'] ?? 0}',
                                color: const Color(0xFF3B82F6),
                              ),
                            ),
                            SizedBox(width: 12.w),
                            Expanded(
                              child: _StatCard(
                                icon: Icons.cancel_outlined,
                                label: 'ملغي',
                                value:
                                    '${stats.value!['cancelled_orders'] ?? 0}',
                                color: AppColors.error500,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 24.h),

                        // Monthly Breakdown
                        _MonthlyBreakdown(
                          monthly: Map<String, dynamic>.from(
                            stats.value!['monthly'] ?? {},
                          ),
                        ),
                      ],
                    ),
                  ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// REVENUE CARD
// ═══════════════════════════════════════════════════════════════════════

class _RevenueCard extends StatelessWidget {
  final double revenue;
  final int orders;

  const _RevenueCard({required this.revenue, required this.orders});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(24.w),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            'إجمالي الإيرادات',
            style: GoogleFonts.cairo(
              fontSize: 14.sp,
              color: Colors.white70,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            '${revenue.toStringAsFixed(2)} د.أ',
            style: GoogleFonts.cairo(
              fontSize: 32.sp,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 12.h),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20.r),
            ),
            child: Text(
              '$orders طلب إجمالي',
              style: GoogleFonts.cairo(
                fontSize: 13.sp,
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// STAT CARD
// ═══════════════════════════════════════════════════════════════════════

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(10.w),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          SizedBox(height: 10.h),
          Text(
            value,
            style: GoogleFonts.cairo(
              fontSize: 22.sp,
              fontWeight: FontWeight.w800,
              color: AppColors.neutral900,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            label,
            style: GoogleFonts.cairo(
              fontSize: 12.sp,
              color: AppColors.neutral500,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// MONTHLY BREAKDOWN
// ═══════════════════════════════════════════════════════════════════════

class _MonthlyBreakdown extends StatelessWidget {
  final Map<String, dynamic> monthly;

  const _MonthlyBreakdown({required this.monthly});

  static const _monthNames = {
    '01': 'يناير',
    '02': 'فبراير',
    '03': 'مارس',
    '04': 'أبريل',
    '05': 'مايو',
    '06': 'يونيو',
    '07': 'يوليو',
    '08': 'أغسطس',
    '09': 'سبتمبر',
    '10': 'أكتوبر',
    '11': 'نوفمبر',
    '12': 'ديسمبر',
  };

  @override
  Widget build(BuildContext context) {
    if (monthly.isEmpty) return const SizedBox.shrink();

    final sorted = monthly.entries.toList()
      ..sort((a, b) => b.key.compareTo(a.key));

    return Container(
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'الأداء الشهري',
            style: GoogleFonts.cairo(
              fontSize: 16.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.neutral900,
            ),
          ),
          SizedBox(height: 16.h),
          ...sorted.map((entry) {
            final parts = entry.key.split('-');
            final monthNum = parts.length > 1 ? parts[1] : '01';
            final monthName = _monthNames[monthNum] ?? entry.key;
            final data = Map<String, dynamic>.from(entry.value as Map);
            final revenue = (data['revenue'] ?? 0).toDouble();
            final orders = data['orders'] ?? 0;

            return Padding(
              padding: EdgeInsets.only(bottom: 12.h),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primary50,
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Center(
                      child: Text(
                        monthName.substring(0, 3),
                        style: GoogleFonts.cairo(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary600,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          monthName,
                          style: GoogleFonts.cairo(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '$orders طلب',
                          style: GoogleFonts.cairo(
                            fontSize: 12.sp,
                            color: AppColors.neutral400,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${revenue.toStringAsFixed(2)} د.أ',
                    style: GoogleFonts.cairo(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w800,
                      color: revenue > 0
                          ? AppColors.success500
                          : AppColors.neutral400,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
