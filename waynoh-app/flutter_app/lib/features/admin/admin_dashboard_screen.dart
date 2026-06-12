import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../core/providers/theme_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/widgets/badge_icon.dart';
import 'providers/dashboard_stats_provider.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(dashboardStatsProvider);
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;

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
                      Color(0xFFF3F4F6), // Neutral 100
                      Color(0xFFE5E7EB), // Neutral 200
                    ],
                  ),
                ),
              ),
            ),
            // Decorative Blob 1
            Positioned(
              top: -100,
              right: -50,
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primaryColor.withValues(alpha: 0.1),
                  border: Border.all(
                    color: AppColors.primaryColor.withValues(alpha: 0.05),
                    width: 50,
                  ),
                ),
              ),
            ),
            // Decorative Blob 2
            Positioned(
              bottom: -50,
              left: -50,
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.accentColor.withValues(alpha: 0.1),
                ),
              ),
            ),

            // 2. Glassmorphic Content with Pull-to-Refresh
            SafeArea(
              child: RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(dashboardStatsProvider);
                  await ref.read(dashboardStatsProvider.future);
                },
                color: AppColors.primaryColor,
                backgroundColor: Colors.white,
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(20.w),
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header
                      _buildHeader(context, isDark, ref),

                      SizedBox(height: 32.h),

                      // Welcome Card
                      _buildWelcomeCard(),

                      SizedBox(height: 32.h),

                      // Quick Stats
                      Text(
                        'نظرة سريعة',
                        style: GoogleFonts.cairo(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.bold,
                          color: AppColors.neutral800,
                        ),
                      ),
                      SizedBox(height: 16.h),

                      statsAsync.when(
                        data: (stats) => Row(
                          children: [
                            Expanded(
                              child: _PremiumStatCard(
                                icon: HeroIcons.photo,
                                title: 'البنرات',
                                value: '${stats.bannersCount}',
                                gradient: AppColors.primaryGradient,
                                iconColor: Colors.white,
                              ),
                            ),
                            SizedBox(width: 16.w),
                            Expanded(
                              child: _PremiumStatCard(
                                icon: HeroIcons.buildingStorefront,
                                title: 'المتاجر',
                                value: '${stats.storesCount}',
                                gradient: AppColors.accentGradient,
                                iconColor: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        loading: () => Row(
                          children: [
                            const Expanded(child: _PremiumStatCardSkeleton()),
                            SizedBox(width: 16.w),
                            const Expanded(child: _PremiumStatCardSkeleton()),
                          ],
                        ),
                        error: (error, stack) => _ErrorStateCard(
                          onRetry: () => ref.invalidate(dashboardStatsProvider),
                        ),
                      ),

                      SizedBox(height: 32.h),

                      // Management Sections
                      Text(
                        'أقسام الإدارة',
                        style: GoogleFonts.cairo(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.bold,
                          color: AppColors.neutral800,
                        ),
                      ),
                      SizedBox(height: 16.h),

                      _PremiumNavigationCard(
                        icon: HeroIcons.buildingStorefront,
                        title: 'إدارة المتاجر',
                        description: 'عرض وإضافة المتاجر وإدارة الاشتراكات',
                        iconColor: AppColors.infoColor,
                        iconBgColor: const Color(0xFFEFF6FF),
                        onTap: () => context.push('/admin/stores'),
                      ),

                      SizedBox(height: 16.h),

                      _PremiumNavigationCard(
                        icon: HeroIcons.photo,
                        title: 'إدارة البنرات',
                        description: 'رفع وحذف وترتيب البنرات الإعلانية',
                        iconColor: AppColors.primaryColor,
                        iconBgColor: AppColors.primary50,
                        onTap: () => context.push('/admin/banners'),
                      ),

                      SizedBox(height: 16.h),

                      _PremiumNavigationCard(
                        icon: HeroIcons.star,
                        title: 'إدارة المتاجر المميزة',
                        description: 'تفعيل وإدارة اشتراكات المتاجر المدفوعة',
                        iconColor: AppColors.warningColor,
                        iconBgColor: AppColors.warning50,
                        badgeCount: statsAsync.maybeWhen(
                          data: (stats) => stats.pendingRequests,
                          orElse: () => 0,
                        ),
                        onTap: () => context.push('/admin/featured-stores'),
                      ),

                      SizedBox(height: 16.h),

                      _PremiumNavigationCard(
                        icon: HeroIcons.cog6Tooth,
                        title: 'إعدادات الصفحة الرئيسية',
                        description: 'التحكم في الأقسام المعروضة',
                        iconColor: AppColors.successColor,
                        iconBgColor: AppColors.success50,
                        onTap: () => context.push('/admin/home-config'),
                      ),

                      SizedBox(height: 16.h),

                      _PremiumNavigationCard(
                        icon: HeroIcons.chartBar,
                        title: 'إحصائيات المتاجر',
                        description: 'عرض تحليلات الطلبات ونسب النجاح',
                        iconColor: const Color(0xFF8B5CF6),
                        iconBgColor: const Color(0xFFF3E8FF),
                        onTap: () => context.push('/admin/stats'),
                      ),

                      SizedBox(height: 16.h),

                      _PremiumNavigationCard(
                        icon: HeroIcons.bellAlert,
                        title: 'إرسال الإشعارات',
                        description: 'إرسال إشعارات مخصصة للمستخدمين والمتاجر',
                        iconColor: const Color(0xFF6366F1),
                        iconBgColor: const Color(0xFFEEF2FF),
                        onTap: () => context.push('/admin/notifications'),
                      ),

                      SizedBox(height: 16.h),

                      _PremiumNavigationCard(
                        icon: HeroIcons.creditCard,
                        title: 'إدارة الاشتراكات',
                        description: 'عرض وتمديد وتجديد اشتراكات المتاجر',
                        iconColor: const Color(0xFF059669),
                        iconBgColor: const Color(0xFFECFDF5),
                        onTap: () => context.push('/admin/subscriptions'),
                      ),

                      SizedBox(height: 16.h),

                      _PremiumNavigationCard(
                        icon: HeroIcons.banknotes,
                        title: 'تعويضات المتاجر',
                        description:
                            'عرض المبالغ المستحقة للمتاجر من كوبونات الإحالة',
                        iconColor: const Color(0xFFDC2626),
                        iconBgColor: const Color(0xFFFFF1F2),
                        onTap: () => context.push('/admin/coupon-compensation'),
                      ),

                      SizedBox(height: 16.h),

                      _PremiumNavigationCard(
                        icon: HeroIcons.clipboardDocumentList,
                        title: 'سجل النشاطات',
                        description: 'عرض جميع إجراءات المشرفين وسجل التغييرات',
                        iconColor: const Color(0xFF6366F1),
                        iconBgColor: const Color(0xFFEEF2FF),
                        onTap: () => context.push('/admin/audit-log'),
                      ),

                      SizedBox(height: 20.h),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, bool isDark, WidgetRef ref) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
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
                icon: const HeroIcon(HeroIcons.arrowRight,
                    size: 20), // RTL Arrow Right is Back
                color: AppColors.neutral800,
                onPressed: () => context.go('/'),
              ),
            ),
            SizedBox(width: 16.w),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'لوحة التحكم',
                  style: GoogleFonts.cairo(
                    fontSize: 20.sp,
                    fontWeight: FontWeight.w900,
                    color: AppColors.neutral900,
                  ),
                ),
                Text(
                  'إدارة التطبيق',
                  style: GoogleFonts.cairo(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w500,
                    color: AppColors.neutral500,
                  ),
                ),
              ],
            ),
          ],
        ),
        // Theme Toggle (Optional, usually handled globally)
      ],
    );
  }

  Widget _buildWelcomeCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(24.w),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryColor, AppColors.primaryLight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24.r),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryColor.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(12.w),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const HeroIcon(
              HeroIcons.shieldCheck,
              color: Colors.white,
              size: 32,
            ),
          ),
          SizedBox(width: 16.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'مرحباً بك، المشرف',
                  style: GoogleFonts.cairo(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  'لديك صلاحيات كاملة لإدارة النظام',
                  style: GoogleFonts.cairo(
                    fontSize: 12.sp,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PremiumStatCard extends StatelessWidget {
  final HeroIcons icon;
  final String title;
  final String value;
  final Gradient gradient;
  final Color iconColor;

  const _PremiumStatCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.gradient,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(8.w),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: HeroIcon(icon, color: iconColor, size: 24),
          ),
          SizedBox(height: 16.h),
          Text(
            value,
            style: GoogleFonts.cairo(
              fontSize: 24.sp,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
          Text(
            title,
            style: GoogleFonts.cairo(
              fontSize: 12.sp,
              fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
        ],
      ),
    );
  }
}

class _PremiumStatCardSkeleton extends StatelessWidget {
  const _PremiumStatCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.neutral100,
      highlightColor: AppColors.neutral50,
      child: Container(
        padding: EdgeInsets.all(20.w),
        decoration: BoxDecoration(
          color: AppColors.neutral100,
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12.r),
              ),
            ),
            SizedBox(height: 16.h),
            Container(
              width: 60,
              height: 24,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4.r),
              ),
            ),
            SizedBox(height: 8.h),
            Container(
              width: 80,
              height: 12,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4.r),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorStateCard extends StatelessWidget {
  final VoidCallback onRetry;

  const _ErrorStateCard({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(24.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: AppColors.errorColor.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.error_outline,
            size: 48,
            color: AppColors.errorColor.withValues(alpha: 0.7),
          ),
          SizedBox(height: 16.h),
          Text(
            'خطأ في تحميل الإحصائيات',
            style: GoogleFonts.cairo(
              fontSize: 16.sp,
              fontWeight: FontWeight.bold,
              color: AppColors.neutral800,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            'تحقق من اتصالك بالإنترنت',
            style: GoogleFonts.cairo(
              fontSize: 12.sp,
              color: AppColors.neutral500,
            ),
          ),
          SizedBox(height: 20.h),
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh, size: 18),
            label: Text(
              'إعادة المحاولة',
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryColor,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(
                horizontal: 24.w,
                vertical: 12.h,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.r),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PremiumNavigationCard extends StatelessWidget {
  final HeroIcons icon;
  final String title;
  final String description;
  final Color iconColor;
  final Color iconBgColor;
  final VoidCallback onTap;
  final int badgeCount;

  const _PremiumNavigationCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.iconColor,
    required this.iconBgColor,
    required this.onTap,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20.r),
          child: Padding(
            padding: EdgeInsets.all(20.w),
            child: Row(
              children: [
                BadgeIcon(
                  count: badgeCount,
                  badgeColor: AppColors.errorColor,
                  child: Container(
                    padding: EdgeInsets.all(14.w),
                    decoration: BoxDecoration(
                      color: iconBgColor,
                      shape: BoxShape.circle,
                    ),
                    child: HeroIcon(
                      icon,
                      color: iconColor,
                      size: 24,
                    ),
                  ),
                ),
                SizedBox(width: 16.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.cairo(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.bold,
                          color: AppColors.neutral900,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        description,
                        style: GoogleFonts.cairo(
                          fontSize: 11.sp,
                          color: AppColors.neutral500,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                const HeroIcon(
                  HeroIcons.chevronLeft,
                  color: AppColors.neutral300,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
