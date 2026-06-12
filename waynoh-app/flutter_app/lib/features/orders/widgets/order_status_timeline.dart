// lib/features/orders/widgets/order_status_timeline.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:intl/intl.dart';
import '../../../core/models/order_model.dart';
import '../../../core/theme/app_colors.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class OrderStatusTimeline extends StatelessWidget {
  final String currentStatus;
  final List<StatusTimelineEntry> timeline;

  const OrderStatusTimeline({
    super.key,
    required this.currentStatus,
    this.timeline = const [],
  });

  @override
  Widget build(BuildContext context) {
    // Define order status flow
    final statuses = [
      {'key': 'pending', 'label': 'تم استلام الطلب', 'icon': HeroIcons.clock},
      {
        'key': 'confirmed',
        'label': 'تم التأكيد',
        'icon': HeroIcons.checkCircle
      },
      {
        'key': 'processing',
        'label': 'قيد التحضير',
        'icon': HeroIcons.shoppingCart
      },
      {'key': 'shipped', 'label': 'تم الشحن', 'icon': HeroIcons.truck},
      {'key': 'delivered', 'label': 'تم التوصيل', 'icon': HeroIcons.checkBadge},
    ];

    // Find current status index
    final int currentIndex =
        statuses.indexWhere((s) => s['key'] == currentStatus);
    final bool isCancelled = currentStatus == 'cancelled';

    if (isCancelled) {
      return _buildCancelledStatus();
    }

    // Build a map of status -> timestamp from the timeline
    final timelineMap = <String, DateTime>{};
    for (final entry in timeline) {
      if (entry.timestamp != null) {
        timelineMap[entry.status.toLowerCase()] = entry.timestamp!;
      }
    }

    return Container(
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const HeroIcon(HeroIcons.mapPin,
                  size: 20, color: AppColors.primaryColor),
              SizedBox(width: 8.w),
              Text(
                'تتبع الطلب',
                style: GoogleFonts.cairo(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.neutral900,
                ),
              ),
            ],
          ),
          SizedBox(height: 20.h),
          ...List.generate(statuses.length, (index) {
            final status = statuses[index];
            final key = status['key'] as String;
            final isCompleted = index <= currentIndex;
            final isActive = index == currentIndex;
            final isLast = index == statuses.length - 1;
            final timestamp = timelineMap[key];

            return _buildTimelineItem(
              label: status['label'] as String,
              icon: status['icon'] as HeroIcons,
              isCompleted: isCompleted,
              isActive: isActive,
              isLast: isLast,
              timestamp: timestamp,
            );
          }),
        ],
      ),
    );
  }

  Widget _buildTimelineItem({
    required String label,
    required HeroIcons icon,
    required bool isCompleted,
    required bool isActive,
    required bool isLast,
    DateTime? timestamp,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Icon and line
        Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isActive
                    ? AppColors.primaryColor
                    : isCompleted
                        ? AppColors.primaryColor.withValues(alpha: 0.85)
                        : Colors.white,
                border: Border.all(
                  color: isCompleted
                      ? AppColors.primaryColor
                      : AppColors.neutral300,
                  width: isActive ? 3 : 2,
                ),
                shape: BoxShape.circle,
                boxShadow: isActive
                    ? [
                        BoxShadow(
                          color: AppColors.primaryColor.withValues(alpha: 0.3),
                          blurRadius: 8,
                          spreadRadius: 2,
                        ),
                      ]
                    : null,
              ),
              child: Center(
                child: HeroIcon(
                  icon,
                  size: 20,
                  color: isCompleted ? Colors.white : AppColors.neutral400,
                  style: HeroIconStyle.solid,
                ),
              ),
            ),
            if (!isLast)
              Container(
                width: 2.5,
                height: 44,
                decoration: BoxDecoration(
                  gradient: isCompleted
                      ? const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AppColors.primaryColor,
                            AppColors.primary300
                          ],
                        )
                      : null,
                  color: isCompleted ? null : AppColors.neutral200,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
          ],
        ),

        SizedBox(width: 12.w),

        // Label + timestamp
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(top: 4.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.cairo(
                    fontSize: 14.sp,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                    color: isCompleted
                        ? AppColors.neutral900
                        : AppColors.neutral500,
                  ),
                ),
                if (timestamp != null && isCompleted)
                  Padding(
                    padding: EdgeInsets.only(top: 2.h),
                    child: Text(
                      _formatTimestamp(timestamp),
                      style: GoogleFonts.cairo(
                        fontSize: 11.sp,
                        color: AppColors.neutral500,
                      ),
                    ),
                  ),
                if (!isLast) SizedBox(height: 12.h),
              ],
            ),
          ),
        ),

        // Active indicator
        if (isActive)
          Container(
            margin: EdgeInsets.only(top: 8.h),
            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
            decoration: BoxDecoration(
              color: AppColors.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6.r),
            ),
            child: Text(
              'الحالية',
              style: GoogleFonts.cairo(
                fontSize: 10.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryColor,
              ),
            ),
          ),
      ],
    );
  }

  String _formatTimestamp(DateTime dt) {
    final local = dt.toLocal();
    final now = DateTime.now();
    final diff = now.difference(local);

    if (diff.inMinutes < 1) return 'الآن';
    if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} دقيقة';
    if (diff.inHours < 24) return 'منذ ${diff.inHours} ساعة';
    return DateFormat('yyyy/MM/dd - hh:mm a', 'ar').format(local);
  }

  Widget _buildCancelledStatus() {
    // Find the cancellation timestamp
    DateTime? cancelledAt;
    for (final entry in timeline) {
      if (entry.status.toLowerCase() == 'cancelled' &&
          entry.timestamp != null) {
        cancelledAt = entry.timestamp;
      }
    }

    return Container(
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        color: AppColors.errorColor.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: AppColors.errorColor.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.errorColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: HeroIcon(
                HeroIcons.xCircle,
                size: 28,
                color: AppColors.errorColor,
                style: HeroIconStyle.solid,
              ),
            ),
          ),
          SizedBox(width: 16.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'تم إلغاء الطلب',
                  style: GoogleFonts.cairo(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.errorColor,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  cancelledAt != null
                      ? 'تم الإلغاء ${_formatTimestamp(cancelledAt)}'
                      : 'تم إلغاء هذا الطلب وإعادة المبلغ',
                  style: GoogleFonts.cairo(
                    fontSize: 13.sp,
                    color: AppColors.neutral600,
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
