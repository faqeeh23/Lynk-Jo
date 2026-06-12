import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';

import '../../core/theme/app_colors.dart';
import '../../core/services/custom_image_cache_manager.dart';
import '../../core/models/store_model.dart';

// Store class is now the canonical core/models/store_model.dart Store.
// All callers should use that type directly.
export '../../core/models/store_model.dart' show Store;

/// Compact Store Card for horizontal lists
class StoreCard extends StatelessWidget {
  final Store store;
  final VoidCallback? onTap;

  const StoreCard({
    super.key,
    required this.store,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 160.w,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Cover Image with Logo
            SizedBox(
              height: 85.h,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Cover Image
                  ClipRRect(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(16.r),
                    ),
                    child: SizedBox(
                      height: 55.h,
                      width: double.infinity,
                      child: CachedNetworkImage(
                        imageUrl: store.bannerUrl ??
                            'https://placehold.co/320x120/1a1a1a/ffffff/png?text=${Uri.encodeComponent(store.name)}',
                        cacheManager: CustomImageCacheManager(),
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppColors.primary500,
                                AppColors.primary600,
                              ],
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                            ),
                          ),
                        ),
                        errorWidget: (context, url, error) => Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppColors.primary500,
                                AppColors.primary600,
                              ],
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Logo (Centered, overlapping)
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        width: 48.w,
                        height: 48.h,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2.w),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.1),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: CachedNetworkImage(
                            imageUrl: store.logoUrl ??
                                'https://placehold.co/100x100/png',
                            cacheManager: CustomImageCacheManager(),
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              color: Colors.grey.shade100,
                            ),
                            errorWidget: (context, url, error) => Container(
                              color: AppColors.primary50,
                              child: Center(
                                child: Text(
                                  store.name.isNotEmpty ? store.name[0] : 'S',
                                  style: GoogleFonts.cairo(
                                    fontSize: 18.sp,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary500,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Store Type Badge (Online/Physical)
                  Positioned(
                    top: 6.h,
                    right: 6.w,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 6.w,
                        vertical: 3.h,
                      ),
                      decoration: BoxDecoration(
                        color: (store.storeType == 'online')
                            ? Colors.blue.withValues(alpha: 0.9)
                            : Colors.green.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            (store.storeType == 'online') ? Icons.language : Icons.storefront,
                            size: 10.sp,
                            color: Colors.white,
                          ),
                          SizedBox(width: 3.w),
                          Text(
                            (store.storeType == 'online') ? 'أونلاين' : 'محل',
                            style: GoogleFonts.cairo(
                              fontSize: 8.sp,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Verified Badge
                  if (store.isVerified)
                    Positioned(
                      top: 6.h,
                      left: 6.w,
                      child: Container(
                        padding: EdgeInsets.all(4.w),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.1),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.verified,
                          size: 12.sp,
                          color: AppColors.primary500,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Content
            Padding(
              padding: EdgeInsets.fromLTRB(10.w, 4.h, 10.w, 10.h),
              child: Column(
                children: [
                  // Store Name
                  Text(
                    store.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.cairo(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.bold,
                      color: AppColors.neutral900,
                    ),
                  ),

                  SizedBox(height: 2.h),

                  // Category
                  Text(
                    (store.category ?? '???'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      fontSize: 10.sp,
                      color: AppColors.neutral500,
                    ),
                  ),

                  SizedBox(height: 4.h),

                  // Location Row with Icon - or Delivery for Online stores
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        (store.storeType == 'online')
                            ? Icons.local_shipping_rounded
                            : Icons.location_on,
                        size: 12.sp,
                        color: (store.storeType == 'online')
                            ? const Color(0xFF00C853)
                            : Colors.red,
                      ),
                      SizedBox(width: 4.w),
                      Flexible(
                        child: Text(
                          (store.storeType == 'online') ? 'متوفر توصيل' : (store.governorate ?? store.area ?? ''),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(
                            fontSize: 10.sp,
                            fontWeight: (store.storeType == 'online')
                                ? FontWeight.w600
                                : FontWeight.normal,
                            color: (store.storeType == 'online')
                                ? const Color(0xFF00C853)
                                : AppColors.neutral600,
                          ),
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: 6.h),

                  // Stats Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Rating
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.star_rounded,
                            size: 12.sp,
                            color: Colors.amber,
                          ),
                          SizedBox(width: 2.w),
                          Text(
                            store.rating == 0
                                ? "جديد"
                                : store.rating.toStringAsFixed(1),
                            style: GoogleFonts.cairo(
                              fontSize: 10.sp,
                              fontWeight: FontWeight.w600,
                              color: AppColors.neutral700,
                            ),
                          ),
                        ],
                      ),

                      Container(
                        margin: EdgeInsets.symmetric(horizontal: 6.w),
                        width: 1,
                        height: 10.h,
                        color: AppColors.neutral200,
                      ),

                      // Followers
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          HeroIcon(
                            HeroIcons.userGroup,
                            size: 10.sp,
                            color: AppColors.neutral500,
                          ),
                          SizedBox(width: 2.w),
                          Text(
                            _formatNumber(store.followerCount),
                            style: GoogleFonts.cairo(
                              fontSize: 10.sp,
                              fontWeight: FontWeight.w600,
                              color: AppColors.neutral700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatNumber(int num) {
    if (num >= 1000) {
      return '${(num / 1000).toStringAsFixed(1)}k';
    }
    return num.toString();
  }
}

/// Full-width Store Card for vertical lists (stores directory)
class StoreListCard extends StatelessWidget {
  final Store store;
  final VoidCallback? onTap;

  const StoreListCard({
    super.key,
    required this.store,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // --- Cover Banner ---
            ClipRRect(
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(16.r),
              ),
              child: SizedBox(
                height: 80.h,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Cover Image
                    CachedNetworkImage(
                      imageUrl: store.bannerUrl ??
                          'https://placehold.co/600x160/1a1a2e/93d5e3/png?text=${Uri.encodeComponent(store.name)}',
                      cacheManager: CustomImageCacheManager(),
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppColors.primary600,
                              AppColors.primary400,
                            ],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          ),
                        ),
                      ),
                      errorWidget: (context, url, error) => Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppColors.primary600,
                              AppColors.primary400,
                            ],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          ),
                        ),
                      ),
                    ),
                    // Dark overlay for readability
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.3),
                          ],
                        ),
                      ),
                    ),
                    // Store Type Badge
                    Positioned(
                      top: 8.h,
                      right: 8.w,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 4.h,
                        ),
                        decoration: BoxDecoration(
                          color: (store.storeType == 'online')
                              ? Colors.blue.withValues(alpha: 0.9)
                              : Colors.green.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              (store.storeType == 'online')
                                  ? Icons.language
                                  : Icons.storefront,
                              size: 11.sp,
                              color: Colors.white,
                            ),
                            SizedBox(width: 4.w),
                            Text(
                              (store.storeType == 'online') ? 'أونلاين' : 'محل',
                              style: GoogleFonts.cairo(
                                fontSize: 10.sp,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Verified Badge
                    if (store.isVerified)
                      Positioned(
                        top: 8.h,
                        left: 8.w,
                        child: Container(
                          padding: EdgeInsets.all(4.w),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.95),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.1),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.verified,
                            size: 14.sp,
                            color: AppColors.primary500,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // --- Info Section ---
            Padding(
              padding: EdgeInsets.fromLTRB(14.w, 10.h, 14.w, 12.h),
              child: Row(
                children: [
                  // Logo
                  Container(
                    width: 52.w,
                    height: 52.h,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border:
                          Border.all(color: AppColors.neutral100, width: 2.w),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: CachedNetworkImage(
                        imageUrl:
                            store.logoUrl ?? 'https://placehold.co/100x100/png',
                        cacheManager: CustomImageCacheManager(),
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          color: Colors.grey.shade100,
                        ),
                        errorWidget: (context, url, error) => Container(
                          color: AppColors.primary50,
                          child: Center(
                            child: Text(
                              store.name.isNotEmpty ? store.name[0] : 'S',
                              style: GoogleFonts.cairo(
                                fontSize: 18.sp,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  SizedBox(width: 12.w),

                  // Store Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Name row
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                store.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.cairo(
                                  fontSize: 15.sp,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.neutral900,
                                ),
                              ),
                            ),
                            if (store.isVerified) ...[
                              SizedBox(width: 4.w),
                              Icon(Icons.verified,
                                  size: 16.sp, color: AppColors.primary500),
                            ],
                          ],
                        ),

                        SizedBox(height: 2.h),

                        // Category
                        Text(
                          (store.category ?? '???'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(
                            fontSize: 12.sp,
                            color: AppColors.neutral500,
                          ),
                        ),

                        SizedBox(height: 6.h),

                        // Bottom row: location + stats
                        Row(
                          children: [
                            // Location
                            Icon(
                              (store.storeType == 'online')
                                  ? Icons.local_shipping_rounded
                                  : Icons.location_on,
                              size: 13.sp,
                              color: (store.storeType == 'online')
                                  ? const Color(0xFF00C853)
                                  : AppColors.neutral400,
                            ),
                            SizedBox(width: 3.w),
                            Flexible(
                              child: Text(
                                (store.storeType == 'online') ? 'متوفر توصيل' : (store.governorate ?? store.area ?? ''),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.cairo(
                                  fontSize: 11.sp,
                                  color: (store.storeType == 'online')
                                      ? const Color(0xFF00C853)
                                      : AppColors.neutral500,
                                ),
                              ),
                            ),

                            Container(
                              margin: EdgeInsets.symmetric(horizontal: 8.w),
                              width: 1,
                              height: 12.h,
                              color: AppColors.neutral200,
                            ),

                            // Rating
                            Icon(Icons.star_rounded,
                                size: 13.sp, color: Colors.amber),
                            SizedBox(width: 2.w),
                            Text(
                              store.rating == 0
                                  ? 'جديد'
                                  : store.rating.toStringAsFixed(1),
                              style: GoogleFonts.cairo(
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w600,
                                color: AppColors.neutral700,
                              ),
                            ),

                            Container(
                              margin: EdgeInsets.symmetric(horizontal: 8.w),
                              width: 1,
                              height: 12.h,
                              color: AppColors.neutral200,
                            ),

                            // Followers
                            HeroIcon(HeroIcons.userGroup,
                                size: 11.sp, color: AppColors.neutral400),
                            SizedBox(width: 2.w),
                            Text(
                              _formatNumber(store.followerCount),
                              style: GoogleFonts.cairo(
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w600,
                                color: AppColors.neutral700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Arrow indicator
                  Padding(
                    padding: EdgeInsets.only(left: 4.w),
                    child: Icon(
                      Icons.arrow_forward_ios,
                      size: 14.sp,
                      color: AppColors.neutral300,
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

  String _formatNumber(int num) {
    if (num >= 1000) {
      return '${(num / 1000).toStringAsFixed(1)}k';
    }
    return num.toString();
  }
}
