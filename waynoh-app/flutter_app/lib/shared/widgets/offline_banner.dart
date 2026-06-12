// lib/shared/widgets/offline_banner.dart
// F16: Animated banner shown when the device is offline
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../core/providers/connectivity_provider.dart';

class OfflineBanner extends ConsumerWidget {
  final Widget child;
  const OfflineBanner({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // isOnlineProvider is now AsyncNotifierProvider<bool>
    // While loading: assume online (no flicker on app start)
    // When data: show banner only if explicitly offline
    final asyncOnline = ref.watch(isOnlineProvider);
    final isOnline = asyncOnline.when(
      data: (v) => v,
      loading: () => true, // assume online while pinging
      error: (_, __) => true, // assume online on error (fail-open)
    );

    return Column(
      children: [
        // AnimatedAlign collapses height to 0 when online so no space is reserved
        ClipRect(
          child: AnimatedAlign(
            alignment: Alignment.topCenter,
            heightFactor: isOnline ? 0.0 : 1.0,
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeInOut,
            child: Container(
              width: double.infinity,
              color: const Color(0xFFDC2626), // error600
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.wifi_off_rounded,
                      color: Colors.white, size: 16.sp),
                  SizedBox(width: 8.w),
                  Text(
                    'لا يوجد اتصال بالإنترنت — البيانات المخزنة فقط',
                    style: GoogleFonts.cairo(
                      fontSize: 12.sp,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}
