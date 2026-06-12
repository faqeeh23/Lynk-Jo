import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:go_router/go_router.dart';
import '../../core/models/admin_store_model.dart';
import '../../core/theme/app_colors.dart';
import 'providers/featured_stores_provider.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class AdminFeaturedStoresScreen extends ConsumerWidget {
  const AdminFeaturedStoresScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
              left: -50,
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.goldAccent.withValues(alpha: 0.05),
                ),
              ),
            ),
            // Decorative Blob 2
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

            // 2. Content with NestedScrollView for Tabs
            DefaultTabController(
              length: 2,
              child: NestedScrollView(
                headerSliverBuilder: (context, innerBoxIsScrolled) => [
                  SliverAppBar(
                    backgroundColor: Colors.transparent,
                    elevation: 0,
                    pinned: true,
                    floating: true,
                    expandedHeight: 120, // Height to accommodate header + tabs
                    leading: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Container(
                        decoration: const BoxDecoration(
                            color: Colors.white, shape: BoxShape.circle),
                        child: IconButton(
                          icon: const HeroIcon(HeroIcons.arrowRight,
                              size: 20, color: AppColors.neutral800),
                          onPressed: () => context.pop(),
                        ),
                      ),
                    ),
                    flexibleSpace: FlexibleSpaceBar(
                      background: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 60, 20, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'إدارة المتاجر المميزة',
                              style: GoogleFonts.cairo(
                                fontSize: 20.sp,
                                fontWeight: FontWeight.w900,
                                color: AppColors.neutral900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    bottom: PreferredSize(
                      preferredSize: const Size.fromHeight(50),
                      child: Container(
                        margin: EdgeInsets.symmetric(
                            horizontal: 20.w, vertical: 0.h),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(16.r),
                        ),
                        child: TabBar(
                          splashBorderRadius: BorderRadius.circular(16.r),
                          labelColor: AppColors.primaryColor,
                          unselectedLabelColor: AppColors.neutral500,
                          indicator: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16.r),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          labelStyle: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold, fontSize: 14.sp),
                          tabs: const [
                            Tab(text: 'المتاجر المميزة'),
                            Tab(text: 'كل المتاجر'),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
                body: const TabBarView(
                  children: [
                    _FeaturedStoresTab(),
                    _AllStoresTab(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// FEATURED STORES TAB
// ═══════════════════════════════════════════════════════════════════════

class _FeaturedStoresTab extends ConsumerWidget {
  const _FeaturedStoresTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storesAsync = ref.watch(featuredStoresProvider);

    return storesAsync.when(
      data: (stores) {
        if (stores.isEmpty) {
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
                    HeroIcons.star,
                    size: 60,
                    color: AppColors.neutral400,
                  ),
                ),
                SizedBox(height: 16.h),
                Text(
                  'لا توجد متاجر مميزة حالياً',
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

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 80),
          physics: const BouncingScrollPhysics(),
          itemCount: stores.length,
          itemBuilder: (context, index) {
            return _PremiumFeaturedStoreCard(store: stores[index]);
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const HeroIcon(HeroIcons.exclamationCircle,
                size: 60, color: AppColors.errorColor),
            SizedBox(height: 16.h),
            Text(
              'حدث خطأ في تحميل المتاجر',
              style: GoogleFonts.cairo(color: AppColors.errorColor),
            ),
            SizedBox(height: 16.h),
            ElevatedButton(
              onPressed: () => ref.refresh(featuredStoresProvider),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryColor,
                foregroundColor: Colors.white,
              ),
              child: Text('إعادة المحاولة', style: GoogleFonts.cairo()),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// ALL STORES TAB
// ═══════════════════════════════════════════════════════════════════════

class _AllStoresTab extends ConsumerWidget {
  const _AllStoresTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storesAsync = ref.watch(allStoresProvider);

    return storesAsync.when(
      data: (stores) {
        if (stores.isEmpty) {
          return Center(
            child: Text(
              'لا توجد متاجر',
              style:
                  GoogleFonts.cairo(fontSize: 18.sp, color: AppColors.neutral500),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 80),
          physics: const BouncingScrollPhysics(),
          itemCount: stores.length,
          itemBuilder: (context, index) {
            return _PremiumAllStoreCard(store: stores[index]);
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const HeroIcon(HeroIcons.exclamationCircle,
                size: 60, color: AppColors.errorColor),
            SizedBox(height: 16.h),
            Text(
              'حدث خطأ في تحميل المتاجر',
              style: GoogleFonts.cairo(color: AppColors.errorColor),
            ),
            SizedBox(height: 16.h),
            ElevatedButton(
              onPressed: () => ref.refresh(allStoresProvider),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryColor,
                foregroundColor: Colors.white,
              ),
              child: Text('إعادة المحاولة', style: GoogleFonts.cairo()),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// PREMIUM FEATURED STORE CARD
// ═══════════════════════════════════════════════════════════════════════

class _PremiumFeaturedStoreCard extends ConsumerWidget {
  final AdminStore store;

  const _PremiumFeaturedStoreCard({required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isExpired = store.isExpired;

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
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Row(
          children: [
            // Logo
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(color: AppColors.neutral200),
                color: AppColors.neutral50,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16.r),
                child: store.logoUrl != null
                    ? CachedNetworkImage(
                        imageUrl: store.logoUrl!,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => const Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        errorWidget: (context, url, error) => const HeroIcon(
                          HeroIcons.buildingStorefront,
                          size: 30,
                          color: AppColors.neutral400,
                        ),
                      )
                    : const HeroIcon(HeroIcons.buildingStorefront,
                        size: 30, color: AppColors.neutral400),
              ),
            ),
            SizedBox(width: 16.w),

            // Store Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    store.name,
                    style: GoogleFonts.cairo(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.bold,
                      color: AppColors.neutral900,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Row(
                    children: [
                      // Status Badge
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 4.h,
                        ),
                        decoration: BoxDecoration(
                          color: isExpired
                              ? AppColors.error50
                              : AppColors.success50,
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Text(
                          isExpired ? 'منتهي' : 'نشط',
                          style: GoogleFonts.cairo(
                            fontSize: 12.sp,
                            color: isExpired
                                ? AppColors.errorColor
                                : AppColors.successColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      // Expiry Date
                      if (store.featuredExpiry != null)
                        Text(
                          _formatExpiryDate(store.featuredExpiry!),
                          style: GoogleFonts.cairo(
                            fontSize: 12.sp,
                            color: AppColors.neutral500,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            // Action Button
            Container(
              decoration: BoxDecoration(
                color: isExpired ? AppColors.warning50 : AppColors.error50,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: IconButton(
                onPressed: () => _showUnfeatureDialog(context, ref),
                icon: HeroIcon(
                  isExpired ? HeroIcons.arrowPath : HeroIcons.xMark,
                  color:
                      isExpired ? AppColors.warningColor : AppColors.errorColor,
                  size: 20,
                ),
                tooltip: isExpired ? 'تجديد' : 'إلغاء الميزة',
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatExpiryDate(String isoDate) {
    try {
      final date = DateTime.parse(isoDate);
      final now = DateTime.now();
      final diff = date.difference(now).inDays;

      if (diff < 0) {
        return 'انتهى منذ ${-diff} يوم';
      } else if (diff == 0) {
        return 'ينتهي اليوم';
      } else {
        return 'ينتهي بعد $diff يوم';
      }
    } catch (e) {
      return isoDate;
    }
  }

  Future<void> _showUnfeatureDialog(BuildContext context, WidgetRef ref) async {
    if (store.isExpired) {
      // Show renew dialog
      await _showFeatureDialog(context, ref, store.id, store.name);
    } else {
      // Show unfeature confirmation
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
            title: Row(
              children: [
                const HeroIcon(HeroIcons.exclamationTriangle,
                    color: AppColors.errorColor),
                SizedBox(width: 8.w),
                Text(
                  'إلغاء الميزة',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            content: Text(
              'هل أنت متأكد من إلغاء ميزة "${store.name}"؟',
              style: GoogleFonts.cairo(color: AppColors.neutral700),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text('إلغاء',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.errorColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r)),
                ),
                child: Text('تأكيد',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      );

      if (confirm == true && context.mounted) {
        try {
          await ref
              .read(featuredStoresNotifierProvider.notifier)
              .unfeatureStore(store.id);

          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  '✓ تم إلغاء ميزة المتجر بنجاح',
                  style: GoogleFonts.cairo(),
                ),
                backgroundColor: AppColors.successColor,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10.r)),
              ),
            );
          }
        } catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'حدث خطأ: $e',
                  style: GoogleFonts.cairo(),
                ),
                backgroundColor: AppColors.errorColor,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10.r)),
              ),
            );
          }
        }
      }
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════
// PREMIUM ALL STORE CARD
// ═══════════════════════════════════════════════════════════════════════

class _PremiumAllStoreCard extends ConsumerWidget {
  final AdminStore store;

  const _PremiumAllStoreCard({required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Row(
          children: [
            // Logo
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(color: AppColors.neutral200),
                color: AppColors.neutral50,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16.r),
                child: store.logoUrl != null
                    ? CachedNetworkImage(
                        imageUrl: store.logoUrl!,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => const Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        errorWidget: (context, url, error) => const HeroIcon(
                          HeroIcons.buildingStorefront,
                          size: 30,
                          color: AppColors.neutral400,
                        ),
                      )
                    : const HeroIcon(HeroIcons.buildingStorefront,
                        size: 30, color: AppColors.neutral400),
              ),
            ),
            SizedBox(width: 16.w),

            // Store Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    store.name,
                    style: GoogleFonts.cairo(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.bold,
                      color: AppColors.neutral900,
                    ),
                  ),
                  if (store.location != null) ...[
                    SizedBox(height: 4.h),
                    Text(
                      store.location!,
                      style: GoogleFonts.cairo(
                        fontSize: 12.sp,
                        color: AppColors.neutral500,
                      ),
                    ),
                  ],
                  if (store.isFeatured && !store.isExpired) ...[
                    SizedBox(height: 8.h),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 4.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.goldAccent.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const HeroIcon(
                            HeroIcons.star,
                            size: 14,
                            color: AppColors.goldAccent,
                            style: HeroIconStyle.solid,
                          ),
                          SizedBox(width: 4.w),
                          Text(
                            'مميز حالياً',
                            style: GoogleFonts.cairo(
                              fontSize: 11.sp,
                              color: AppColors.goldAccent,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Action Button
            if (!store.isFeatured || store.isExpired)
              ElevatedButton.icon(
                onPressed: () =>
                    _showFeatureDialog(context, ref, store.id, store.name),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.goldAccent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  elevation: 0,
                ),
                icon: const HeroIcon(
                  HeroIcons.star,
                  size: 16,
                  color: Colors.white,
                ),
                label: Text(
                  'تمييز',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// FEATURE STORE DIALOG
// ═══════════════════════════════════════════════════════════════════════

Future<void> _showFeatureDialog(
  BuildContext context,
  WidgetRef ref,
  String storeId,
  String storeName,
) async {
  int selectedDays = 30;
  final durations = [7, 15, 30, 60, 90];

  final result = await showDialog<int>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) {
        final expiryDate = DateTime.now().add(Duration(days: selectedDays));
        final formattedDate = DateFormat('yyyy-MM-dd').format(expiryDate);

        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
            title: Text(
              'جعل المتجر مميز',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'المتجر: $storeName',
                  style: GoogleFonts.cairo(
                      fontWeight: FontWeight.w600, color: AppColors.neutral700),
                ),
                SizedBox(height: 16.h),
                Text(
                  'مدة الاشتراك:',
                  style: GoogleFonts.cairo(
                      fontSize: 14.sp, color: AppColors.neutral600),
                ),
                SizedBox(height: 8.h),
                Wrap(
                  spacing: 8,
                  children: durations.map((days) {
                    final isSelected = selectedDays == days;
                    return ChoiceChip(
                      label: Text(
                        '$days يوم',
                        style: GoogleFonts.cairo(
                          color:
                              isSelected ? Colors.white : AppColors.neutral800,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      selected: isSelected,
                      onSelected: (selected) {
                        if (selected) {
                          setState(() => selectedDays = days);
                        }
                      },
                      selectedColor: AppColors.goldAccent,
                      backgroundColor: AppColors.neutral100,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20.r)),
                      side: BorderSide.none,
                    );
                  }).toList(),
                ),
                SizedBox(height: 16.h),
                Container(
                  padding: EdgeInsets.all(12.w),
                  decoration: BoxDecoration(
                    color: AppColors.goldAccent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: AppColors.goldAccent.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const HeroIcon(
                        HeroIcons.calendar,
                        size: 20,
                        color: AppColors.goldAccent,
                      ),
                      SizedBox(width: 8.w),
                      Text(
                        'ينتهي في: $formattedDate',
                        style: GoogleFonts.cairo(
                          fontSize: 13.sp,
                          color: AppColors.goldAccent,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('إلغاء',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, selectedDays),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.goldAccent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r)),
                ),
                child: Text('تأكيد',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      },
    ),
  );

  if (result != null && context.mounted) {
    try {
      await ref
          .read(featuredStoresNotifierProvider.notifier)
          .featureStore(storeId, result);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '✓ تم جعل المتجر مميز لمدة $result يوم',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: AppColors.successColor,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.r)),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'حدث خطأ: $e',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: AppColors.errorColor,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.r)),
          ),
        );
      }
    }
  }
}
