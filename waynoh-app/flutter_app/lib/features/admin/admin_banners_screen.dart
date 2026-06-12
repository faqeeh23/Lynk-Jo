import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/banner_model.dart';
import '../../core/providers/banners_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/exceptions/api_exception.dart';
import '../../core/utils/confirmation_dialog.dart';
import '../../core/utils/snackbar.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class AdminBannersScreen extends ConsumerWidget {
  const AdminBannersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bannersAsync = ref.watch(bannersProvider);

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
                  color: AppColors.primaryColor.withValues(alpha: 0.05),
                ),
              ),
            ),

            // 2. Content
            SafeArea(
              child: Column(
                children: [
                  // Custom Header
                  _buildHeader(context),

                  Expanded(
                    child: bannersAsync.when(
                      data: (banners) => _BannersList(banners: banners),
                      loading: () => const Center(
                        child: CircularProgressIndicator(),
                      ),
                      error: (error, stack) => Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const HeroIcon(
                              HeroIcons.exclamationCircle,
                              size: 60,
                              color: AppColors.errorColor,
                            ),
                            SizedBox(height: 16.h),
                            Text(
                              'حدث خطأ في تحميل البنرات',
                              style: GoogleFonts.cairo(
                                fontSize: 16.sp,
                                color: AppColors.errorColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 16.h),
                            ElevatedButton(
                              onPressed: () => ref.refresh(bannersProvider),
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
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _pickAndUploadImage(context, ref),
          backgroundColor: AppColors.primaryColor,
          elevation: 4,
          icon: const HeroIcon(
            HeroIcons.plus,
            color: Colors.white,
          ),
          label: Text(
            'إضافة بنر',
            style: GoogleFonts.cairo(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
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
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'إدارة البنرات',
                style: GoogleFonts.cairo(
                  fontSize: 20.sp,
                  fontWeight: FontWeight.w900,
                  color: AppColors.neutral900,
                ),
              ),
              Text(
                'تحكم في البنرات الإعلانية في الصفحة الرئيسية',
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
    );
  }

  /// Pick image and upload to backend
  Future<void> _pickAndUploadImage(BuildContext context, WidgetRef ref) async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        imageQuality: 85,
      );

      if (image == null) return;

      if (!context.mounted) return;

      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => Center(
          child: Container(
            padding: EdgeInsets.all(24.w),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20.r),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                SizedBox(height: 16.h),
                Text(
                  'جاري رفع البنر...',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
      );

      try {
        final bytes = await image.readAsBytes();
        await ref.read(bannersProvider.notifier).uploadBanner(
              bytes,
              image.name,
            );

        if (!context.mounted) return;
        Navigator.pop(context); // Close loading dialog

        // Show success message
        AppSnackBar.showSuccess(
          context,
          'تم رفع البنر بنجاح',
          onUndo: null,
        );
      } catch (e) {
        if (!context.mounted) return;
        Navigator.pop(context); // Close loading dialog

        final error =
            e is ApiException ? e : ApiException(message: e.toString());
        AppSnackBar.showError(
          context,
          error.arabicMessage,
        );
      }
    } catch (e) {
      if (!context.mounted) return;

      AppSnackBar.showError(
        context,
        'حدث خطأ في اختيار الصورة',
      );
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════
// BANNERS LIST
// ═══════════════════════════════════════════════════════════════════════

class _BannersList extends ConsumerWidget {
  final List<AppBanner> banners;

  const _BannersList({required this.banners});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (banners.isEmpty) {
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
                HeroIcons.photo,
                size: 60,
                color: AppColors.neutral400,
              ),
            ),
            SizedBox(height: 16.h),
            Text(
              'لا توجد بنرات حالياً',
              style: GoogleFonts.cairo(
                fontSize: 18.sp,
                fontWeight: FontWeight.bold,
                color: AppColors.neutral600,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              'اضغط على زر "+" لإضافة بنر جديد',
              style: GoogleFonts.cairo(
                fontSize: 14.sp,
                color: AppColors.neutral500,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 80),
      physics: const BouncingScrollPhysics(),
      itemCount: banners.length,
      itemBuilder: (context, index) {
        final banner = banners[index];
        return _PremiumBannerCard(banner: banner);
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// PREMIUM BANNER CARD
// ═══════════════════════════════════════════════════════════════════════

class _PremiumBannerCard extends ConsumerWidget {
  final AppBanner banner;

  const _PremiumBannerCard({required this.banner});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      margin: EdgeInsets.only(bottom: 20.h),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner Image with Status Overlay
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
                child: AspectRatio(
                  aspectRatio: 2.2, // Cinematic aspect ratio
                  child: CachedNetworkImage(
                    imageUrl: banner.imageUrl,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      color: AppColors.neutral100,
                      child: const Center(
                        child: CircularProgressIndicator(),
                      ),
                    ),
                    errorWidget: (context, url, error) => Container(
                      color: AppColors.neutral100,
                      child: const HeroIcon(
                        HeroIcons.photo,
                        size: 40,
                        color: AppColors.neutral400,
                      ),
                    ),
                  ),
                ),
              ),
              // Status Badge
              Positioned(
                top: 12.h,
                left: 12.w,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 6.h,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(8.r),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: banner.isActive
                              ? AppColors.successColor
                              : AppColors.neutral400,
                          shape: BoxShape.circle,
                        ),
                      ),
                      SizedBox(width: 6.w),
                      Text(
                        banner.isActive ? 'نشط' : 'غير نشط',
                        style: GoogleFonts.cairo(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.bold,
                          color: AppColors.neutral800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // Banner Info & Actions
          Padding(
            padding: EdgeInsets.all(16.w),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(10.w),
                  decoration: BoxDecoration(
                    color: AppColors.primary50,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Text(
                    '#${banner.order}',
                    style: GoogleFonts.cairo(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primaryColor,
                    ),
                  ),
                ),
                SizedBox(width: 16.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ترتيب العرض',
                        style: GoogleFonts.cairo(
                          fontSize: 12.sp,
                          color: AppColors.neutral500,
                        ),
                      ),
                    ],
                  ),
                ),
                // Delete Button
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.error50,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: IconButton(
                    onPressed: () => _showDeleteConfirmation(context, ref),
                    icon: const HeroIcon(
                      HeroIcons.trash,
                      color: AppColors.errorColor,
                      size: 20,
                    ),
                    tooltip: 'حذف البنر',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Show delete confirmation dialog
  Future<void> _showDeleteConfirmation(
      BuildContext context, WidgetRef ref) async {
    final confirm = await ConfirmationDialog.showDanger(
      context,
      title: 'حذف البنر',
      message:
          'هل أنت متأكد من حذف هذا البنر؟ لا يمكن استرجاع البنر بعد الحذف.',
    );

    if (confirm != true) return;
    if (!context.mounted) return;

    try {
      await ref.read(bannersProvider.notifier).deleteBanner(banner.id);

      if (!context.mounted) return;

      AppSnackBar.showSuccess(
        context,
        'تم حذف البنر بنجاح',
        onUndo: null,
      );
    } catch (e) {
      if (!context.mounted) return;

      final error = e as ApiException;
      AppSnackBar.showError(
        context,
        error.arabicMessage,
      );
    }
  }
}
