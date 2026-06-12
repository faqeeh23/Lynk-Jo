import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../core/providers/repository_providers.dart';
import 'package:photo_view/photo_view.dart';
import '../../core/models/review_model.dart';
import '../../core/providers/reviews_provider.dart';
import '../../core/theme/app_colors.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

// ══════════════════════════════════════════════════════════════════
// STAR RATING DISPLAY
// ══════════════════════════════════════════════════════════════════

class StarRatingDisplay extends StatelessWidget {
  final double rating;
  final int? reviewCount;
  final double size;
  final bool showCount;

  const StarRatingDisplay({
    super.key,
    required this.rating,
    this.reviewCount,
    this.size = 18,
    this.showCount = true,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ...List.generate(5, (index) {
          final starValue = index + 1;
          IconData icon;
          if (rating >= starValue) {
            icon = Icons.star_rounded;
          } else if (rating >= starValue - 0.5) {
            icon = Icons.star_half_rounded;
          } else {
            icon = Icons.star_outline_rounded;
          }
          return Icon(icon, size: size, color: const Color(0xFFFFB800));
        }),
        if (showCount && reviewCount != null) ...[
          SizedBox(width: 6.w),
          Text(
            '($reviewCount)',
            style: GoogleFonts.cairo(
              fontSize: size * 0.7,
              color: AppColors.neutral500,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }
}

// ══════════════════════════════════════════════════════════════════
// INTERACTIVE STAR RATING INPUT
// ══════════════════════════════════════════════════════════════════

class StarRatingInput extends StatelessWidget {
  final int rating;
  final ValueChanged<int> onChanged;
  final double size;

  const StarRatingInput({
    super.key,
    required this.rating,
    required this.onChanged,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(5, (index) {
        final starValue = index + 1;
        return GestureDetector(
          onTap: () => onChanged(starValue),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 4.w),
            child: Icon(
              starValue <= rating
                  ? Icons.star_rounded
                  : Icons.star_outline_rounded,
              size: size,
              color: starValue <= rating
                  ? const Color(0xFFFFB800)
                  : AppColors.neutral300,
            ),
          ),
        );
      }),
    );
  }
}

// ══════════════════════════════════════════════════════════════════
// REVIEW CARD
// ══════════════════════════════════════════════════════════════════

class ReviewCard extends StatelessWidget {
  final Review review;

  const ReviewCard({super.key, required this.review});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.neutral100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // User row
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.neutral200,
                backgroundImage:
                    review.userPhoto != null && review.userPhoto!.isNotEmpty
                        ? NetworkImage(review.userPhoto!)
                        : null,
                child: review.userPhoto == null || review.userPhoto!.isEmpty
                    ? const Icon(Icons.person, size: 18, color: Colors.white)
                    : null,
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.userName,
                      style: GoogleFonts.cairo(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColors.neutral800,
                      ),
                    ),
                    if (review.createdAt != null)
                      Text(
                        DateFormat('yyyy/MM/dd', 'ar')
                            .format(review.createdAt!),
                        style: GoogleFonts.cairo(
                          fontSize: 11.sp,
                          color: AppColors.neutral400,
                        ),
                      ),
                  ],
                ),
              ),
              StarRatingDisplay(
                rating: review.rating.toDouble(),
                showCount: false,
                size: 14,
              ),
            ],
          ),
          // Comment
          if (review.comment.isNotEmpty) ...[
            SizedBox(height: 10.h),
            Text(
              review.comment,
              style: GoogleFonts.cairo(
                fontSize: 13.sp,
                color: AppColors.neutral700,
                height: 1.6,
              ),
            ),
          ],
          // Review Images
          if (review.images.isNotEmpty) ...[
            SizedBox(height: 10.h),
            SizedBox(
              height: 80,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: review.images.length,
                separatorBuilder: (_, __) => SizedBox(width: 8.w),
                itemBuilder: (context, index) {
                  return GestureDetector(
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (_) => Dialog(
                          backgroundColor: Colors.transparent,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12.r),
                            child: PhotoView(
                              imageProvider: CachedNetworkImageProvider(
                                  review.images[index]),
                              minScale: PhotoViewComputedScale.contained,
                              maxScale: PhotoViewComputedScale.covered * 2,
                              backgroundDecoration:
                                  const BoxDecoration(color: Colors.black87),
                            ),
                          ),
                        ),
                      );
                    },
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8.r),
                      child: CachedNetworkImage(
                        imageUrl: review.images[index],
                        width: 80,
                        height: 80,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Container(
                          color: AppColors.neutral200,
                          child: const Center(
                              child: CircularProgressIndicator(strokeWidth: 2)),
                        ),
                        errorWidget: (_, __, ___) => Container(
                          color: AppColors.neutral200,
                          child: const Icon(Icons.broken_image,
                              color: AppColors.neutral400),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════
// PRODUCT REVIEWS SECTION (for product detail screen)
// ══════════════════════════════════════════════════════════════════

class ProductReviewsSection extends ConsumerWidget {
  final String productId;

  const ProductReviewsSection({super.key, required this.productId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviewsAsync = ref.watch(productReviewsProvider(productId));

    return reviewsAsync.when(
      data: (reviews) {
        if (reviews.isEmpty) {
          return Padding(
            padding: EdgeInsets.symmetric(vertical: 16.h),
            child: Center(
              child: Text(
                'لا توجد تقييمات بعد',
                style: GoogleFonts.cairo(
                  fontSize: 14.sp,
                  color: AppColors.neutral400,
                ),
              ),
            ),
          );
        }

        // Calculate stats
        final count = reviews.length;
        final avgRating = reviews.fold<double>(
              0,
              (sum, r) => sum + (r.rating),
            ) /
            count;
        final breakdown = <int, int>{1: 0, 2: 0, 3: 0, 4: 0, 5: 0};
        for (final r in reviews) {
          final star = r.rating.round().clamp(1, 5);
          breakdown[star] = (breakdown[star] ?? 0) + 1;
        }

        return GestureDetector(
          onTap: () => _showAllReviews(context, reviews),
          child: Container(
            padding: EdgeInsets.all(16.w),
            decoration: BoxDecoration(
              color: AppColors.neutral50,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(color: AppColors.neutral200),
            ),
            child: Row(
              children: [
                // Left: Average + Stars
                Column(
                  children: [
                    Text(
                      avgRating.toStringAsFixed(1),
                      style: GoogleFonts.cairo(
                        fontSize: 32.sp,
                        fontWeight: FontWeight.w900,
                        color: AppColors.neutral900,
                        height: 1.1,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    StarRatingDisplay(rating: avgRating, size: 16),
                    SizedBox(height: 4.h),
                    Text(
                      '$count تقييم',
                      style: GoogleFonts.cairo(
                        fontSize: 12.sp,
                        color: AppColors.neutral500,
                      ),
                    ),
                  ],
                ),
                SizedBox(width: 16.w),
                // Right: Breakdown bars
                Expanded(
                  child: Column(
                    children: List.generate(5, (i) {
                      final star = 5 - i;
                      final barCount = breakdown[star] ?? 0;
                      final pct = count > 0 ? barCount / count : 0.0;
                      return Padding(
                        padding: EdgeInsets.symmetric(vertical: 2.h),
                        child: Row(
                          children: [
                            Text(
                              '$star',
                              style: GoogleFonts.cairo(
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w700,
                                color: AppColors.neutral600,
                              ),
                            ),
                            SizedBox(width: 4.w),
                            const Icon(Icons.star, size: 12, color: Colors.amber),
                            SizedBox(width: 6.w),
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(4.r),
                                child: LinearProgressIndicator(
                                  value: pct,
                                  minHeight: 6,
                                  backgroundColor: AppColors.neutral200,
                                  valueColor: const AlwaysStoppedAnimation(
                                      Colors.amber),
                                ),
                              ),
                            ),
                            SizedBox(width: 6.w),
                            SizedBox(
                              width: 20.w,
                              child: Text(
                                '$barCount',
                                style: GoogleFonts.cairo(
                                  fontSize: 11.sp,
                                  color: AppColors.neutral500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ),
                ),
                SizedBox(width: 8.w),
                const Icon(Icons.arrow_forward_ios,
                    size: 16, color: AppColors.neutral400),
              ],
            ),
          ),
        );
      },
      loading: () => Padding(
        padding: EdgeInsets.all(24.w),
        child: const Center(child: CircularProgressIndicator()),
      ),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  void _showAllReviews(BuildContext context, List<Review> reviews) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AllReviewsSheet(reviews: reviews),
    );
  }
}

// ══════════════════════════════════════════════════════════════════
// ALL REVIEWS BOTTOM SHEET
// ══════════════════════════════════════════════════════════════════

class _AllReviewsSheet extends StatelessWidget {
  final List<Review> reviews;
  const _AllReviewsSheet({required this.reviews});

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
          ),
          child: Column(
            children: [
              // Handle
              Padding(
                padding: EdgeInsets.symmetric(vertical: 12.h),
                child: Container(
                  width: 40.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: AppColors.neutral300,
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
              ),
              // Header
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20.w),
                child: Row(
                  children: [
                    Text(
                      'جميع التقييمات',
                      style: GoogleFonts.cairo(
                        fontSize: 20.sp,
                        fontWeight: FontWeight.w800,
                        color: AppColors.neutral900,
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 10.w, vertical: 3.h),
                      decoration: BoxDecoration(
                        color: AppColors.primary100,
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: Text(
                        '${reviews.length}',
                        style: GoogleFonts.cairo(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary600,
                        ),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon:
                          const Icon(Icons.close, color: AppColors.neutral500),
                    ),
                  ],
                ),
              ),
              const Divider(color: AppColors.neutral200),
              // Reviews List
              Expanded(
                child: ListView.separated(
                  controller: scrollController,
                  padding: EdgeInsets.all(16.w),
                  itemCount: reviews.length,
                  separatorBuilder: (_, __) => SizedBox(height: 12.h),
                  itemBuilder: (context, index) =>
                      ReviewCard(review: reviews[index]),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ══════════════════════════════════════════════════════════════════
// SUBMIT REVIEW DIALOG
// ══════════════════════════════════════════════════════════════════

class SubmitReviewDialog extends ConsumerStatefulWidget {
  final String orderId;
  final String productId;
  final String storeId;
  final String productName;

  const SubmitReviewDialog({
    super.key,
    required this.orderId,
    required this.productId,
    required this.storeId,
    required this.productName,
  });

  @override
  ConsumerState<SubmitReviewDialog> createState() => _SubmitReviewDialogState();
}

class _SubmitReviewDialogState extends ConsumerState<SubmitReviewDialog> {
  int _rating = 0;
  final _commentController = TextEditingController();
  bool _isSubmitting = false;
  final List<XFile> _selectedImages = [];
  final _picker = ImagePicker();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    if (_selectedImages.length >= 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('الحد الأقصى 3 صور', style: GoogleFonts.cairo()),
          backgroundColor: AppColors.neutral600,
        ),
      );
      return;
    }

    final picked = await _picker.pickMultiImage(
      maxWidth: 1200,
      maxHeight: 1200,
      imageQuality: 80,
    );

    if (picked.isNotEmpty) {
      setState(() {
        final remaining = 3 - _selectedImages.length;
        _selectedImages.addAll(picked.take(remaining));
      });
    }
  }

  Future<List<String>> _uploadImages() async {
    if (_selectedImages.isEmpty) return [];
    final urls = <String>[];
    for (final xfile in _selectedImages) {
      final bytes = await xfile.readAsBytes();
      final result = await ref
          .read(storeRepositoryProvider)
          .uploadReviewImage(bytes, xfile.name);
      result.fold((_) {}, (url) {
        if (url.isNotEmpty) urls.add(url);
      });
    }
    return urls;
  }

  Future<void> _submit() async {
    if (_rating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('يرجى اختيار التقييم', style: GoogleFonts.cairo()),
          backgroundColor: AppColors.error500,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    // Upload images first
    List<String> imageUrls = [];
    try {
      imageUrls = await _uploadImages();
    } catch (e) {
      debugPrint('Image upload error: $e');
    }

    final api = ref.read(reviewsApiProvider);
    final result = await api.createReview(
      orderId: widget.orderId,
      productId: widget.productId,
      storeId: widget.storeId,
      rating: _rating,
      comment: _commentController.text.trim(),
      images: imageUrls,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (result['id'] != null) {
      // Success
      ref.invalidate(productReviewsProvider(widget.productId));
      ref.invalidate(storeReviewsProvider(widget.storeId));
      ref.invalidate(storeReviewStatsProvider(widget.storeId));
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('شكراً لتقييمك! ✨', style: GoogleFonts.cairo()),
          backgroundColor: AppColors.success500,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['detail'] ?? 'فشل في إرسال التقييم',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: AppColors.error500,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24.r)),
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(24.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'قيّم المنتج',
                style: GoogleFonts.cairo(
                  fontSize: 20.sp,
                  fontWeight: FontWeight.w800,
                  color: AppColors.neutral900,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                widget.productName,
                style: GoogleFonts.cairo(
                  fontSize: 14.sp,
                  color: AppColors.neutral500,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              SizedBox(height: 20.h),
              StarRatingInput(
                rating: _rating,
                onChanged: (v) => setState(() => _rating = v),
              ),
              SizedBox(height: 16.h),
              TextField(
                controller: _commentController,
                maxLines: 3,
                textAlign: TextAlign.right,
                decoration: InputDecoration(
                  hintText: 'أضف تعليقك (اختياري)...',
                  hintStyle: GoogleFonts.cairo(color: AppColors.neutral400),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16.r),
                    borderSide: const BorderSide(color: AppColors.neutral200),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16.r),
                    borderSide: const BorderSide(color: AppColors.neutral200),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16.r),
                    borderSide: const BorderSide(color: AppColors.primary500),
                  ),
                ),
                style: GoogleFonts.cairo(fontSize: 14.sp),
              ),
              SizedBox(height: 12.h),

              // Image picker section
              Row(
                children: [
                  Text(
                    'أضف صور (اختياري)',
                    style: GoogleFonts.cairo(
                      fontSize: 13.sp,
                      color: AppColors.neutral600,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${_selectedImages.length}/3',
                    style: GoogleFonts.cairo(
                      fontSize: 12.sp,
                      color: AppColors.neutral400,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8.h),
              SizedBox(
                height: 80,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    ..._selectedImages.asMap().entries.map((entry) {
                      return Padding(
                        padding: EdgeInsets.only(left: 8.w),
                        child: Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8.r),
                              child: Image.file(
                                File(entry.value.path),
                                width: 80,
                                height: 80,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: GestureDetector(
                                onTap: () => setState(
                                    () => _selectedImages.removeAt(entry.key)),
                                child: Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: const BoxDecoration(
                                    color: Colors.black54,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.close,
                                      size: 14, color: Colors.white),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    if (_selectedImages.length < 3)
                      GestureDetector(
                        onTap: _pickImages,
                        child: Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: AppColors.neutral100,
                            borderRadius: BorderRadius.circular(8.r),
                            border: Border.all(
                              color: AppColors.neutral300,
                              style: BorderStyle.solid,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.add_photo_alternate_outlined,
                                  color: AppColors.neutral500, size: 24),
                              Text(
                                'إضافة',
                                style: GoogleFonts.cairo(
                                  fontSize: 10.sp,
                                  color: AppColors.neutral500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              SizedBox(height: 20.h),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary500,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                    elevation: 0,
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          'إرسال التقييم',
                          style: GoogleFonts.cairo(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
