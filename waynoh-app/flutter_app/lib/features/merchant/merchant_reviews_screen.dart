import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../core/models/review_model.dart';
import '../../core/theme/app_colors.dart';
import 'presentation/providers/merchant_repository_provider.dart';

class MerchantReviewsScreen extends HookConsumerWidget {
  final String storeId;
  const MerchantReviewsScreen({super.key, required this.storeId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviews = useState<List<Review>>([]);
    final isLoading = useState(true);
    final error = useState<String?>(null);

    Future<void> loadReviews() async {
      isLoading.value = true;
      error.value = null;
      final result =
          await ref.read(merchantRepositoryProvider).getMyReviews(storeId);
      result.fold(
        (f) {
          error.value = f.message;
          isLoading.value = false;
        },
        (list) {
          reviews.value = list
              .map((e) => Review.fromJson(Map<String, dynamic>.from(e)))
              .toList();
          isLoading.value = false;
        },
      );
    }

    useEffect(() {
      loadReviews();
      return null;
    }, const []);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: AppColors.primary600,
        foregroundColor: Colors.white,
        title: Text('تقييمات المتجر',
            style: GoogleFonts.cairo(
                fontSize: 18.sp, fontWeight: FontWeight.bold)),
        centerTitle: true,
        elevation: 0,
      ),
      body: isLoading.value
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary500))
          : error.value != null
              ? Center(child: Text(error.value!, style: GoogleFonts.cairo()))
              : reviews.value.isEmpty
                  ? _EmptyState()
                  : RefreshIndicator(
                      onRefresh: loadReviews,
                      color: AppColors.primary500,
                      child: ListView.separated(
                        padding: EdgeInsets.all(16.w),
                        itemCount: reviews.value.length,
                        separatorBuilder: (_, __) => SizedBox(height: 12.h),
                        itemBuilder: (context, i) => _ReviewCard(
                          review: reviews.value[i],
                          onReplyChanged: (updated) {
                            final current = List<Review>.from(reviews.value);
                            current[i] = updated;
                            reviews.value = current;
                          },
                          storeId: storeId,
                        ),
                      ),
                    ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const HeroIcon(HeroIcons.star, size: 64, color: Color(0xFFCBD5E1)),
          SizedBox(height: 16.h),
          Text('لا توجد تقييمات بعد',
              style: GoogleFonts.cairo(
                  fontSize: 16.sp, fontWeight: FontWeight.bold)),
          SizedBox(height: 8.h),
          Text('ستظهر تقييمات زبائنك هنا',
              style: GoogleFonts.cairo(fontSize: 13.sp, color: Colors.grey)),
        ],
      ),
    );
  }
}

class _ReviewCard extends HookConsumerWidget {
  final Review review;
  final ValueChanged<Review> onReplyChanged;
  final String storeId;

  const _ReviewCard(
      {required this.review,
      required this.onReplyChanged,
      required this.storeId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isReplying = useState(false);
    final isSaving = useState(false);
    final controller =
        useTextEditingController(text: review.merchantReply ?? '');

    Future<void> saveReply() async {
      final text = controller.text.trim();
      if (text.isEmpty) return;
      isSaving.value = true;
      final result = await ref
          .read(merchantRepositoryProvider)
          .addReviewReply(review.id, text);
      if (context.mounted) {
        result.fold(
          (_) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text('فشل حفظ الرد', style: GoogleFonts.cairo()),
              backgroundColor: Colors.red)),
          (_) {
            onReplyChanged(review.copyWith(
                merchantReply: text, merchantRepliedAt: DateTime.now()));
            isReplying.value = false;
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text('تم حفظ ردّك', style: GoogleFonts.cairo()),
                backgroundColor: Colors.green));
          },
        );
      }
      isSaving.value = false;
    }

    Future<void> deleteReply() async {
      isSaving.value = true;
      final result = await ref
          .read(merchantRepositoryProvider)
          .deleteReviewReply(review.id);
      if (!result.isRight()) {
        // keep current state on error
        isSaving.value = false;
        return;
      }
      controller.clear();
      onReplyChanged(
          review.copyWith(merchantReply: null, merchantRepliedAt: null));
      isReplying.value = false;
      isSaving.value = false;
    }

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 3))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Header – avatar + name + stars
          Row(
            textDirection: TextDirection.rtl,
            children: [
              CircleAvatar(
                radius: 18.r,
                backgroundImage: review.userPhoto != null
                    ? NetworkImage(review.userPhoto!)
                    : null,
                backgroundColor: AppColors.primary100,
                child: review.userPhoto == null
                    ? Text(
                        review.userName.isNotEmpty ? review.userName[0] : '?',
                        style: GoogleFonts.cairo(
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary600))
                    : null,
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(review.userName,
                        style: GoogleFonts.cairo(
                            fontWeight: FontWeight.bold, fontSize: 13.sp)),
                    Row(
                      textDirection: TextDirection.rtl,
                      children: List.generate(
                          5,
                          (i) => Icon(
                                i < review.rating
                                    ? Icons.star_rounded
                                    : Icons.star_outline_rounded,
                                size: 14,
                                color: const Color(0xFFFFB800),
                              )),
                    ),
                  ],
                ),
              ),
              if (review.createdAt != null)
                Text(
                  '${review.createdAt!.day}/${review.createdAt!.month}/${review.createdAt!.year}',
                  style: GoogleFonts.cairo(fontSize: 10.sp, color: Colors.grey),
                ),
            ],
          ),

          // Comment
          if (review.comment.isNotEmpty) ...[
            SizedBox(height: 10.h),
            Text(review.comment,
                style: GoogleFonts.cairo(
                    fontSize: 13.sp, color: const Color(0xFF475569)),
                textDirection: TextDirection.rtl),
          ],

          // Images
          if (review.images.isNotEmpty) ...[
            SizedBox(height: 8.h),
            SizedBox(
              height: 70,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                reverse: true,
                itemCount: review.images.length,
                separatorBuilder: (_, __) => SizedBox(width: 6.w),
                itemBuilder: (_, i) => ClipRRect(
                  borderRadius: BorderRadius.circular(8.r),
                  child: Image.network(review.images[i],
                      width: 70, height: 70, fit: BoxFit.cover),
                ),
              ),
            ),
          ],

          const Divider(height: 20),

          // Existing reply display
          if (review.merchantReply != null && !isReplying.value) ...[
            Container(
              padding: EdgeInsets.all(10.w),
              decoration: BoxDecoration(
                color: AppColors.primary50,
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(color: AppColors.primary200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const HeroIcon(HeroIcons.chatBubbleBottomCenterText,
                          size: 16, color: AppColors.primary600),
                      Text('ردّ المتجر',
                          style: GoogleFonts.cairo(
                              fontSize: 11.sp,
                              color: AppColors.primary600,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                  SizedBox(height: 4.h),
                  Text(review.merchantReply!,
                      style: GoogleFonts.cairo(fontSize: 13.sp),
                      textDirection: TextDirection.rtl),
                ],
              ),
            ),
            SizedBox(height: 8.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed:
                      isSaving.value ? null : () => isReplying.value = true,
                  icon: const HeroIcon(HeroIcons.pencil, size: 14),
                  label:
                      Text('تعديل', style: GoogleFonts.cairo(fontSize: 12.sp)),
                  style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary600),
                ),
                SizedBox(width: 4.w),
                TextButton.icon(
                  onPressed: isSaving.value ? null : deleteReply,
                  icon: const HeroIcon(HeroIcons.trash, size: 14),
                  label: Text('حذف', style: GoogleFonts.cairo(fontSize: 12.sp)),
                  style: TextButton.styleFrom(foregroundColor: Colors.red),
                ),
              ],
            ),
          ],

          // No reply yet or editing
          if (review.merchantReply == null && !isReplying.value)
            TextButton.icon(
              onPressed: () => isReplying.value = true,
              icon: const HeroIcon(HeroIcons.chatBubbleLeft, size: 16),
              label: Text('ردّ على التقييم',
                  style: GoogleFonts.cairo(fontSize: 13.sp)),
              style:
                  TextButton.styleFrom(foregroundColor: AppColors.primary600),
            ),

          if (isReplying.value) ...[
            SizedBox(height: 8.h),
            TextField(
              controller: controller,
              textDirection: TextDirection.rtl,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'اكتب ردّك هنا...',
                hintStyle: GoogleFonts.cairo(color: Colors.grey),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.r),
                    borderSide: const BorderSide(color: AppColors.primary200)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.r),
                    borderSide: const BorderSide(
                        color: AppColors.primary500, width: 2)),
                contentPadding: EdgeInsets.all(12.w),
              ),
              style: GoogleFonts.cairo(fontSize: 13.sp),
            ),
            SizedBox(height: 8.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => isReplying.value = false,
                  child: Text('إلغاء', style: GoogleFonts.cairo()),
                ),
                SizedBox(width: 8.w),
                ElevatedButton(
                  onPressed: isSaving.value ? null : saveReply,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary600,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10.r)),
                  ),
                  child: isSaving.value
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : Text('حفظ الرد',
                          style: GoogleFonts.cairo(color: Colors.white)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
