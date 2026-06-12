import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../core/theme/app_colors.dart';

/// Call this wherever a guest tries to access a protected feature.
/// Shows a bottom sheet with login / sign-up options.
Future<void> showGuestPrompt(BuildContext context, {String? feature}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _GuestPromptSheet(feature: feature),
  );
}

class _GuestPromptSheet extends StatelessWidget {
  final String? feature;
  const _GuestPromptSheet({this.feature});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
      ),
      padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 32.h),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2.r)),
          ),
          SizedBox(height: 24.h),
          // Icon
          Container(
            padding: EdgeInsets.all(16.w),
            decoration: const BoxDecoration(
              color: AppColors.primary50,
              shape: BoxShape.circle,
            ),
            child: const HeroIcon(HeroIcons.lockClosed,
                size: 32, color: AppColors.primary600),
          ),
          SizedBox(height: 16.h),
          // Title
          Text(
            feature != null
                ? 'سجّل دخولك للوصول لـ$feature'
                : 'هذه الميزة تحتاج تسجيل دخول',
            style:
                GoogleFonts.cairo(fontSize: 17.sp, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 8.h),
          Text(
            'أنشئ حساباً مجانياً أو سجّل دخولك للاستمتاع بتجربة كاملة',
            style: GoogleFonts.cairo(fontSize: 13.sp, color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 28.h),
          // Login button
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                context.push('/login');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary600,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r)),
                elevation: 0,
              ),
              child: Text('تسجيل الدخول',
                  style: GoogleFonts.cairo(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.white)),
            ),
          ),
          SizedBox(height: 12.h),
          // Sign up button
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton(
              onPressed: () {
                Navigator.pop(context);
                context.push('/signup');
              },
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.primary400, width: 1.5),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r)),
              ),
              child: Text('إنشاء حساب جديد',
                  style: GoogleFonts.cairo(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary600)),
            ),
          ),
          SizedBox(height: 12.h),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('متابعة التصفح',
                style: GoogleFonts.cairo(
                    fontSize: 14.sp, color: Colors.grey[600])),
          ),
        ],
      ),
    );
  }
}
