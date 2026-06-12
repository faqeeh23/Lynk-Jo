// lib/features/admin/admin_stores_screen.dart
// Admin Stores Management Screen — Premium Studio-Style

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shimmer/shimmer.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../core/theme/app_colors.dart';
import 'providers/admin_stores_provider.dart';

class AdminStoresScreen extends ConsumerStatefulWidget {
  const AdminStoresScreen({super.key});

  @override
  ConsumerState<AdminStoresScreen> createState() => _AdminStoresScreenState();
}

class _AdminStoresScreenState extends ConsumerState<AdminStoresScreen> {
  @override
  void initState() {
    super.initState();
    // Fetch stores on first load
    Future.microtask(() {
      ref.read(adminStoresProvider.notifier).fetchStores();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminStoresProvider);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.backgroundColor,
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => context.push('/admin/stores/add'),
          backgroundColor: AppColors.primaryColor,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add_rounded, size: 22),
          label: Text(
            'إضافة متجر',
            style:
                GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 14.sp),
          ),
          elevation: 6,
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
        body: Stack(
          children: [
            // Background gradient
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFF3F4F6), Color(0xFFE5E7EB)],
                  ),
                ),
              ),
            ),
            // Decorative blob
            Positioned(
              top: -80,
              left: -40,
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.accentColor.withValues(alpha: 0.1),
                ),
              ),
            ),

            SafeArea(
              child: RefreshIndicator(
                onRefresh: () async {
                  await ref.read(adminStoresProvider.notifier).fetchStores();
                },
                color: AppColors.primaryColor,
                backgroundColor: Colors.white,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    // Header
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                        child: _buildHeader(context),
                      ),
                    ),

                    SliverToBoxAdapter(child: SizedBox(height: 24.h)),

                    // Stats bar
                    if (!state.isLoading && state.error == null)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 20.w),
                          child: _buildStatsBar(state),
                        ),
                      ),

                    SliverToBoxAdapter(child: SizedBox(height: 20.h)),

                    // Content
                    if (state.isLoading)
                      SliverToBoxAdapter(child: _buildLoadingSkeleton())
                    else if (state.error != null)
                      SliverToBoxAdapter(child: _buildErrorCard(state.error!))
                    else if (state.stores.isEmpty)
                      SliverToBoxAdapter(child: _buildEmptyState())
                    else
                      SliverPadding(
                        padding: EdgeInsets.symmetric(horizontal: 16.w),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) =>
                                _buildStoreCard(state.stores[index]),
                            childCount: state.stores.length,
                          ),
                        ),
                      ),

                    SliverToBoxAdapter(child: SizedBox(height: 100.h)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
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
                'إدارة المتاجر',
                style: GoogleFonts.cairo(
                  fontSize: 20.sp,
                  fontWeight: FontWeight.w900,
                  color: AppColors.neutral900,
                ),
              ),
              Text(
                'عرض وإضافة المتاجر وإدارة الاشتراكات',
                style: GoogleFonts.cairo(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w500,
                  color: AppColors.neutral500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatsBar(AdminStoresState state) {
    final total = state.stores.length;
    final premium = state.stores.where((s) => s['package'] == 'premium').length;
    final pro = state.stores.where((s) => s['package'] == 'pro').length;
    final standard = total - premium - pro;

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryColor.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _statItem('الإجمالي', '$total', Colors.white),
          Container(width: 1, height: 36, color: Colors.white24),
          _statItem('بريميوم', '$premium', const Color(0xFFFFD54F)),
          Container(width: 1, height: 36, color: Colors.white24),
          _statItem('برو', '$pro', const Color(0xFF93d5e3)),
          Container(width: 1, height: 36, color: Colors.white24),
          _statItem('أساسي', '$standard', Colors.white70),
        ],
      ),
    );
  }

  Widget _statItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.cairo(
            fontSize: 20.sp,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.cairo(
            fontSize: 11.sp,
            color: Colors.white.withValues(alpha: 0.8),
          ),
        ),
      ],
    );
  }

  Widget _buildStoreCard(Map<String, dynamic> store) {
    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Row(
          children: [
            // Store icon avatar
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(14.r),
              ),
              child: const Center(
                child: HeroIcon(
                  HeroIcons.buildingStorefront,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
            SizedBox(width: 14.w),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    store['name'] ?? '—',
                    style: GoogleFonts.cairo(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.bold,
                      color: AppColors.neutral900,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 2.h),
                  Row(
                    children: [
                      const HeroIcon(HeroIcons.envelope,
                          size: 13, color: AppColors.neutral400),
                      SizedBox(width: 4.w),
                      Expanded(
                        child: Text(
                          store['email'] ?? '—',
                          style: GoogleFonts.cairo(
                            fontSize: 12.sp,
                            color: AppColors.neutral500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(width: 8.w),
            // Package badge — tap to change
            GestureDetector(
              onTap: () => _showPackageDialog(store),
              child: _buildPackageBadge(store['package'] ?? 'standard'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPackageBadge(String package) {
    final config = _packageConfig(package);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
      decoration: BoxDecoration(
        gradient: config['gradient'] as LinearGradient,
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: [
          BoxShadow(
            color: (config['shadowColor'] as Color).withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        config['label'] as String,
        style: GoogleFonts.cairo(
          fontSize: 11.sp,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }

  Map<String, dynamic> _packageConfig(String package) {
    switch (package.toLowerCase()) {
      case 'premium':
        return {
          'label': 'بريميوم',
          'gradient': const LinearGradient(
            colors: [Color(0xFFFFD54F), Color(0xFFFFA000)],
          ),
          'shadowColor': const Color(0xFFFFA000),
        };
      case 'pro':
        return {
          'label': 'برو',
          'gradient': const LinearGradient(
            colors: [Color(0xFF93d5e3), Color(0xFF6bb8ca)],
          ),
          'shadowColor': const Color(0xFF6bb8ca),
        };
      default:
        return {
          'label': 'أساسي',
          'gradient': const LinearGradient(
            colors: [Color(0xFF94A3B8), Color(0xFF64748B)],
          ),
          'shadowColor': const Color(0xFF64748B),
        };
    }
  }

  void _showPackageDialog(Map<String, dynamic> store) {
    final storeId = store['id'] as String;
    final currentPkg =
        (store['package'] ?? 'standard').toString().toLowerCase();
    final packages = ['standard', 'pro', 'premium'];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 24.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.neutral300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            SizedBox(height: 20.h),
            Text(
              'تغيير الباقة — ${store['name'] ?? ''}',
              style: GoogleFonts.cairo(
                fontSize: 16.sp,
                fontWeight: FontWeight.bold,
                color: AppColors.neutral900,
              ),
            ),
            SizedBox(height: 20.h),
            ...packages.map((pkg) {
              final config = _packageConfig(pkg);
              final isSelected = pkg == currentPkg;
              return Padding(
                padding: EdgeInsets.only(bottom: 10.h),
                child: Material(
                  color: isSelected ? AppColors.primary50 : Colors.white,
                  borderRadius: BorderRadius.circular(14.r),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14.r),
                    onTap: () async {
                      Navigator.pop(ctx);
                      if (pkg == currentPkg) return;
                      // Show loading
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'جاري تحديث الباقة...',
                            style: GoogleFonts.cairo(),
                          ),
                          backgroundColor: AppColors.primaryColor,
                          duration: const Duration(seconds: 2),
                        ),
                      );
                      final ok = await ref
                          .read(adminStoresProvider.notifier)
                          .updatePackage(storeId: storeId, newPackage: pkg);
                      if (mounted) {
                        ScaffoldMessenger.of(context).clearSnackBars();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              ok
                                  ? 'تم تحديث الباقة بنجاح ✅'
                                  : 'فشل تحديث الباقة ❌',
                              style: GoogleFonts.cairo(),
                            ),
                            backgroundColor: ok
                                ? AppColors.successColor
                                : AppColors.errorColor,
                          ),
                        );
                      }
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 16.w, vertical: 14.h),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14.r),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primaryColor
                              : AppColors.neutral200,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          _buildPackageBadge(pkg),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: Text(
                              config['label'] as String,
                              style: GoogleFonts.cairo(
                                fontSize: 15.sp,
                                fontWeight: FontWeight.w700,
                                color: AppColors.neutral800,
                              ),
                            ),
                          ),
                          if (isSelected)
                            const Icon(Icons.check_circle,
                                color: AppColors.primaryColor, size: 22),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingSkeleton() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Column(
        children: List.generate(
          5,
          (_) => Shimmer.fromColors(
            baseColor: AppColors.neutral100,
            highlightColor: AppColors.neutral50,
            child: Container(
              height: 80,
              margin: EdgeInsets.only(bottom: 12.h),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16.r),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorCard(String error) {
    return Padding(
      padding: EdgeInsets.all(20.w),
      child: Container(
        padding: EdgeInsets.all(32.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20.r),
          border:
              Border.all(color: AppColors.errorColor.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Icon(Icons.error_outline,
                size: 48, color: AppColors.errorColor.withValues(alpha: 0.7)),
            SizedBox(height: 16.h),
            Text(
              error,
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                  fontSize: 14.sp, color: AppColors.neutral700),
            ),
            SizedBox(height: 20.h),
            ElevatedButton.icon(
              onPressed: () =>
                  ref.read(adminStoresProvider.notifier).fetchStores(),
              icon: const Icon(Icons.refresh, size: 18),
              label: Text('إعادة المحاولة',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r)),
                padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 12.h),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: EdgeInsets.all(20.w),
      child: Container(
        padding: EdgeInsets.all(40.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Column(
          children: [
            Container(
              padding: EdgeInsets.all(16.w),
              decoration: const BoxDecoration(
                color: AppColors.primary50,
                shape: BoxShape.circle,
              ),
              child: const HeroIcon(HeroIcons.buildingStorefront,
                  size: 40, color: AppColors.primaryColor),
            ),
            SizedBox(height: 16.h),
            Text(
              'لا توجد متاجر بعد',
              style: GoogleFonts.cairo(
                fontSize: 16.sp,
                fontWeight: FontWeight.bold,
                color: AppColors.neutral700,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              'اضغط على زر "إضافة متجر" لإنشاء متجر جديد',
              style: GoogleFonts.cairo(
                  fontSize: 13.sp, color: AppColors.neutral500),
            ),
          ],
        ),
      ),
    );
  }
}
