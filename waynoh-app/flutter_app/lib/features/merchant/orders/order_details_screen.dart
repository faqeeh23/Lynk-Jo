import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../presentation/providers/merchant_repository_provider.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'merchant_order_receipt_screen.dart';

class OrderDetailsScreen extends HookConsumerWidget {
  final String orderId;
  const OrderDetailsScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;

    final isLoading = useState(true);
    final isUpdating = useState(false);
    final order = useState<Map<String, dynamic>?>(null);

    Future<void> loadOrder() async {
      if (user == null) return;
      isLoading.value = true;
      final result =
          await ref.read(merchantRepositoryProvider).getOrderDetails(orderId);
      result.fold(
        (f) => debugPrint('Error loading order: ${f.message}'),
        (data) {
          if (data['order'] != null) {
            order.value = Map<String, dynamic>.from(data['order']);
          }
        },
      );
      isLoading.value = false;
    }

    useEffect(() {
      loadOrder();
      return null;
    }, [orderId]);

    Future<void> updateStatus(String status) async {
      isUpdating.value = true;
      final result = await ref
          .read(merchantRepositoryProvider)
          .updateOrderStatus(orderId, status);
      if (context.mounted) {
        result.fold(
          (f) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(f.message),
            backgroundColor: Colors.red,
          )),
          (_) {
            order.value = {...?order.value, 'status': status};
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text("تم تحديث حالة الطلب إلى ${getStatusLabel(status)}"),
              backgroundColor: Colors.green,
            ));
          },
        );
      }
      isUpdating.value = false;
    }

    if (isLoading.value) {
      return const Scaffold(
          body: Center(
              child: CircularProgressIndicator(color: AppColors.primary500)));
    }

    if (order.value == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text("الطلب غير موجود")),
      );
    }

    final o = order.value!;
    final status = o['status'] ?? 'pending';
    final date = o['created_at'] != null
        ? DateTime.parse(o['created_at'])
        : DateTime.now();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text(
          "تفاصيل الطلب",
          style: GoogleFonts.cairo(
              fontWeight: FontWeight.bold,
              fontSize: 17.sp,
              color: const Color(0xFF1E293B)),
        ),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_forward, color: Color(0xFF1E293B)),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.receipt_long_outlined,
                color: AppColors.primary500),
            tooltip: 'طباعة الفاتورة',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => MerchantOrderReceiptScreen(order: o),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20.w),
        child: Column(
          children: [
            // Status Card
            _OrderCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text("حالة الطلب",
                      style: GoogleFonts.cairo(
                          fontSize: 12.sp, color: Colors.grey)),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(DateFormat.yMMMd('ar_JO').add_jm().format(date),
                          style: GoogleFonts.cairo(
                              fontSize: 12.sp, color: Colors.grey)),
                      Text(getStatusLabel(status),
                          style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              fontSize: 20.sp,
                              color: AppColors.primary600)),
                    ],
                  ),
                  SizedBox(height: 20.h),
                  const Divider(color: Color(0xFFF1F5F9)),
                  SizedBox(height: 10.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (status == 'pending')
                        _ActionButton(
                            label: "تجهيز الطلب",
                            color: Colors.blue,
                            onPressed: () => updateStatus('processing')),
                      if (status == 'processing')
                        _ActionButton(
                            label: "شحن الطلب",
                            color: AppColors.primary500,
                            onPressed: () => updateStatus('shipped')),
                      if (status == 'shipped')
                        _ActionButton(
                            label: "تأكيد التوصيل",
                            color: Colors.green,
                            onPressed: () => updateStatus('delivered')),
                      if (['pending', 'processing'].contains(status)) ...[
                        SizedBox(width: 10.w),
                        _ActionButton(
                            label: "إلغاء",
                            color: Colors.red,
                            isOutline: true,
                            onPressed: () => updateStatus('cancelled')),
                      ]
                    ],
                  ),
                ],
              ),
            ),

            SizedBox(height: 20.h),

            // Items
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text("المنتجات (${(o['items'] as List?)?.length ?? 0})",
                    style: GoogleFonts.cairo(
                        fontWeight: FontWeight.bold, fontSize: 16.sp)),
              ],
            ),
            SizedBox(height: 10.h),
            _OrderCard(
              child: Column(
                children: [
                  ...((o['items'] as List?)?.map((p) => Padding(
                            padding: EdgeInsets.only(bottom: 12.h),
                            child: Row(
                              children: [
                                Text("x${p['quantity'] ?? 1}",
                                    style: GoogleFonts.cairo(
                                        fontWeight: FontWeight.bold,
                                        backgroundColor:
                                            const Color(0xFFF1F5F9))),
                                const Spacer(),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(p['name'] ?? p['name_ar'] ?? '',
                                        style: GoogleFonts.cairo(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14.sp)),
                                    Text("${p['price']} د.أ",
                                        style: GoogleFonts.cairo(
                                            fontSize: 12.sp,
                                            color: Colors.grey)),
                                  ],
                                ),
                              ],
                            ),
                          )) ??
                      []),
                  const Divider(color: Color(0xFFF1F5F9)),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("${o['total_price']} د.أ",
                          style: GoogleFonts.cairo(
                              fontWeight: FontWeight.w900,
                              fontSize: 18.sp,
                              color: AppColors.primary600)),
                      Text("الإجمالي",
                          style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold, fontSize: 16.sp)),
                    ],
                  ),
                ],
              ),
            ),

            SizedBox(height: 20.h),

            // Customer & Shipping Info
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text("معلومات العميل والتوصيل",
                    style: GoogleFonts.cairo(
                        fontWeight: FontWeight.bold, fontSize: 16.sp)),
              ],
            ),
            SizedBox(height: 10.h),
            _OrderCard(
              child: Column(
                children: [
                  // Customer Name
                  if ((o['shipping_details'] as Map?)
                          ?.containsKey('full_name') ==
                      true)
                    _InfoRow(
                      icon: HeroIcons.user,
                      label: "الاسم",
                      value: o['shipping_details']['full_name'] ?? '',
                    ),
                  // Phone
                  if ((o['shipping_details'] as Map?)
                          ?.containsKey('phone_number') ==
                      true)
                    _InfoRow(
                      icon: HeroIcons.phone,
                      label: "الهاتف",
                      value: o['shipping_details']['phone_number'] ?? '',
                    ),
                  // Governorate
                  if ((o['shipping_details'] as Map?)
                          ?.containsKey('governorate') ==
                      true)
                    _InfoRow(
                      icon: HeroIcons.mapPin,
                      label: "المحافظة",
                      value: o['shipping_details']['governorate'] ?? '',
                    ),
                  // Detailed Address
                  if ((o['shipping_details'] as Map?)
                          ?.containsKey('detailed_address') ==
                      true)
                    _InfoRow(
                      icon: HeroIcons.home,
                      label: "العنوان",
                      value: o['shipping_details']['detailed_address'] ?? '',
                    ),
                  // Notes
                  if (o['notes'] != null &&
                      o['notes'].toString().isNotEmpty) ...[
                    const Divider(color: Color(0xFFF1F5F9)),
                    _InfoRow(
                      icon: HeroIcons.chatBubbleBottomCenterText,
                      label: "ملاحظات",
                      value: o['notes'],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String getStatusLabel(String status) {
    switch (status) {
      case 'pending':
        return 'قيد الانتظار';
      case 'processing':
        return 'جاري التجهيز';
      case 'shipped':
        return 'تم الشحن';
      case 'delivered':
        return 'تم التوصيل';
      case 'cancelled':
        return 'ملغي';
      default:
        return status;
    }
  }

  Color getStatusColor(String status) {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'processing':
        return Colors.blue;
      case 'shipped':
        return Colors.purple;
      case 'delivered':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      default:
        return AppColors.primary600;
    }
  }
}

class _OrderCard extends StatelessWidget {
  final Widget child;
  const _OrderCard({required this.child});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)
          ]),
      child: child,
    );
  }
}

class _InfoRow extends StatelessWidget {
  final HeroIcons icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12.h),
      child: Row(
        children: [
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.left,
              style: GoogleFonts.cairo(
                fontSize: 14.sp,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF1E293B),
              ),
            ),
          ),
          SizedBox(width: 10.w),
          Text(
            label,
            style: GoogleFonts.cairo(
              fontSize: 13.sp,
              color: const Color(0xFF64748B),
            ),
          ),
          SizedBox(width: 8.w),
          HeroIcon(icon, size: 18, color: AppColors.primary500),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onPressed;
  final bool isOutline;

  const _ActionButton(
      {required this.label,
      required this.color,
      required this.onPressed,
      this.isOutline = false});

  @override
  Widget build(BuildContext context) {
    return isOutline
        ? OutlinedButton(
            onPressed: onPressed,
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: color),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.r)),
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
            ),
            child: Text(label,
                style: GoogleFonts.cairo(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 12.sp)),
          )
        : ElevatedButton(
            onPressed: onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: color,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.r)),
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              elevation: 0,
            ),
            child: Text(label,
                style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold, fontSize: 12.sp)),
          );
  }
}
