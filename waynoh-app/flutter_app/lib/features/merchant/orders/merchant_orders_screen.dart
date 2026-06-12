import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../presentation/providers/merchant_repository_provider.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class MerchantOrdersScreen extends HookConsumerWidget {
  const MerchantOrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;

    final isLoading = useState(true);
    final isRefreshing = useState(false);
    final orders = useState<List<dynamic>>([]);

    Future<void> loadOrders() async {
      if (user == null) return;
      try {
        final uid = user['uid'] ?? user['id'] ?? '';
        final storeResult =
            await ref.read(merchantRepositoryProvider).getMyStore(uid);
        await storeResult.fold(
          (_) async {},
          (store) async {
            final sid = store['id']?.toString();
            if (sid != null) {
              final ordersResult = await ref
                  .read(merchantRepositoryProvider)
                  .getMerchantOrders(sid);
              ordersResult.fold(
                (_) {},
                (orderList) => orders.value = orderList,
              );
            }
          },
        );
      } catch (e) {
        debugPrint('Error loading merchant orders: $e');
      } finally {
        isLoading.value = false;
        isRefreshing.value = false;
      }
    }

    useEffect(() {
      loadOrders();
      return null;
    }, [user != null]);

    Color getStatusColor(String status) {
      switch (status) {
        case 'pending':
          return const Color(0xFFF59E0B);
        case 'processing':
          return const Color(0xFF3B82F6);
        case 'shipped':
          return AppColors.primary500;
        case 'delivered':
          return const Color(0xFF10B981);
        case 'cancelled':
          return const Color(0xFFEF4444);
        default:
          return Colors.grey;
      }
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

    if (isLoading.value) {
      return const Scaffold(
          body: Center(
              child: CircularProgressIndicator(color: AppColors.primary500)));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text(
          "الطلبات",
          style: GoogleFonts.cairo(
              fontWeight: FontWeight.bold,
              fontSize: 17.sp,
              color: const Color(0xFF1E293B)),
        ),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_forward, color: Color(0xFF1E293B)),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: loadOrders,
        color: AppColors.primary500,
        child: orders.value.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.inventory_2_outlined,
                        size: 60, color: Color(0xFFE2E8F0)),
                    SizedBox(height: 15.h),
                    Text("لا توجد طلبات حتى الآن",
                        style: GoogleFonts.cairo(
                            fontSize: 16.sp, color: Colors.grey)),
                  ],
                ),
              )
            : ListView.builder(
                padding: EdgeInsets.all(15.w),
                itemCount: orders.value.length,
                itemBuilder: (ctx, idx) {
                  final order = orders.value[idx];
                  final status = order['status'] ?? 'pending';
                  final date = order['created_at'] != null
                      ? DateTime.parse(order['created_at'])
                      : DateTime.now();

                  return GestureDetector(
                    onTap: () =>
                        context.push('/merchant/orders/${order['id']}'),
                    child: Container(
                      margin: EdgeInsets.only(bottom: 12.h),
                      padding: EdgeInsets.all(15.w),
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16.r),
                          boxShadow: [
                            BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 10)
                          ]),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 10.w, vertical: 4.h),
                                decoration: BoxDecoration(
                                    color: getStatusColor(status)
                                        .withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(8.r)),
                                child: Text(getStatusLabel(status),
                                    style: GoogleFonts.cairo(
                                        color: getStatusColor(status),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12.sp)),
                              ),
                              Text(
                                  DateFormat.yMMMd('ar_JO')
                                      .add_jm()
                                      .format(date),
                                  style: GoogleFonts.cairo(
                                      fontSize: 12.sp, color: Colors.grey)),
                            ],
                          ),
                          Padding(
                              padding: EdgeInsets.symmetric(vertical: 8.h),
                              child: const Divider(color: Color(0xFFF1F5F9))),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text("${order['total_price']} د.أ",
                                  style: GoogleFonts.cairo(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18.sp,
                                      color: AppColors.primary600)),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                      "${(order['items'] as List?)?.length ?? 0} منتجات",
                                      style: GoogleFonts.cairo(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14.sp)),
                                  Text(
                                      "#${order['id'].toString().substring(0, 8)}",
                                      style: GoogleFonts.cairo(
                                          fontSize: 12.sp, color: Colors.grey)),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
