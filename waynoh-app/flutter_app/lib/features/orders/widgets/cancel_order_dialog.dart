// lib/features/orders/widgets/cancel_order_dialog.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/cancellation_policy.dart';
import '../../../core/providers/api_providers.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class CancelOrderDialog extends HookConsumerWidget {
  final String orderId;
  final VoidCallback onSuccess;

  const CancelOrderDialog({
    super.key,
    required this.orderId,
    required this.onSuccess,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedReason = useState<String?>(null);
    final customReason = useTextEditingController();
    final isLoading = useState(false);

    final reasons = CancellationPolicy.getCancellationReasons();

    Future<void> cancelOrder() async {
      if (selectedReason.value == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('يرجى اختيار سبب الإلغاء', style: GoogleFonts.cairo()),
            backgroundColor: AppColors.errorColor,
          ),
        );
        return;
      }

      if (selectedReason.value == 'سبب آخر' &&
          customReason.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('يرجى كتابة السبب', style: GoogleFonts.cairo()),
            backgroundColor: AppColors.errorColor,
          ),
        );
        return;
      }

      isLoading.value = true;

      try {
        final reason = selectedReason.value == 'سبب آخر'
            ? customReason.text.trim()
            : selectedReason.value!;

        final ordersApi = ref.read(ordersApiProvider);
        final result = await ordersApi.cancelOrder(orderId, reason);

        isLoading.value = false;

        if (result['success'] == true) {
          if (context.mounted) {
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'تم إلغاء الطلب بنجاح',
                  style: GoogleFonts.cairo(),
                ),
                backgroundColor: Colors.green,
              ),
            );
            onSuccess();
          }
        } else {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  result['message'] ?? 'فشل في إلغاء الطلب',
                  style: GoogleFonts.cairo(),
                ),
                backgroundColor: AppColors.errorColor,
              ),
            );
          }
        }
      } catch (e) {
        isLoading.value = false;
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content:
                  Text('حدث خطأ: ${e.toString()}', style: GoogleFonts.cairo()),
              backgroundColor: AppColors.errorColor,
            ),
          );
        }
      }
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded,
                color: AppColors.errorColor),
            SizedBox(width: 12.w),
            Text(
              'إلغاء الطلب',
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.w700,
                fontSize: 18.sp,
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'هل أنت متأكد من إلغاء هذا الطلب؟',
                style: GoogleFonts.cairo(
                  fontSize: 14.sp,
                  color: AppColors.neutral700,
                ),
              ),
              SizedBox(height: 16.h),
              Text(
                'سبب الإلغاء:',
                style: GoogleFonts.cairo(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 12.h),
              ...reasons.map((reason) {
                return RadioListTile<String>(
                  title: Text(reason, style: GoogleFonts.cairo(fontSize: 13.sp)),
                  value: reason,
                  // ignore: deprecated_member_use
                  groupValue: selectedReason.value,
                  // ignore: deprecated_member_use
                  onChanged: (value) => selectedReason.value = value,
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                );
              }),
              if (selectedReason.value == 'سبب آخر') ...[
                SizedBox(height: 12.h),
                TextField(
                  controller: customReason,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'اكتب السبب...',
                    hintStyle: GoogleFonts.cairo(color: AppColors.neutral400),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    filled: true,
                    fillColor: AppColors.neutral50,
                  ),
                  style: GoogleFonts.cairo(fontSize: 14.sp),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: isLoading.value ? null : () => Navigator.pop(context),
            child: Text(
              'تراجع',
              style: GoogleFonts.cairo(color: AppColors.neutral600),
            ),
          ),
          ElevatedButton(
            onPressed: isLoading.value ? null : cancelOrder,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.errorColor,
            ),
            child: isLoading.value
                ? const SizedBox(
                    height: 16,
                    width: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    'إلغاء الطلب',
                    style: GoogleFonts.cairo(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
