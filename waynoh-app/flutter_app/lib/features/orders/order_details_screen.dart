import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/models/order_model.dart';
import '../../core/providers/orders_provider.dart';
import '../../core/providers/api_providers.dart';
import '../../core/providers/repository_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/cancellation_policy.dart';
import 'widgets/order_status_timeline.dart';
import 'widgets/cancel_order_dialog.dart';
import '../reviews/review_widgets.dart';
import 'order_receipt_screen.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class OrderDetailsScreen extends ConsumerWidget {
  final String orderId;

  const OrderDetailsScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderIdArg =
        GoRouterState.of(context).pathParameters['id'] ?? orderId;
    final orderAsync = ref.watch(liveOrderProvider(orderIdArg));

    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon:
              const Icon(Icons.arrow_back_ios_new, color: AppColors.neutral900),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'تفاصيل الطلب',
          style: GoogleFonts.cairo(
            fontSize: 18.sp,
            fontWeight: FontWeight.w700,
            color: AppColors.neutral900,
          ),
        ),
        actions: [
          orderAsync.whenData((order) {
                if (order == null) return const SizedBox.shrink();
                return IconButton(
                  icon: const Icon(Icons.receipt_long_outlined,
                      color: AppColors.primary500),
                  tooltip: 'عرض الفاتورة',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => OrderReceiptScreen(order: order),
                    ),
                  ),
                );
              }).value ??
              const SizedBox.shrink(),
        ],
      ),
      body: orderAsync.when(
        data: (order) {
          if (order == null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline,
                      size: 64, color: AppColors.neutral400),
                  SizedBox(height: 16.h),
                  Text(
                    'الطلب غير موجود',
                    style: GoogleFonts.cairo(
                      fontSize: 16.sp,
                      color: AppColors.neutral600,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView(
            padding: EdgeInsets.all(20.w),
            children: [
              // Order Status Timeline
              OrderStatusTimeline(
                  currentStatus: order.status, timeline: order.timeline),
              SizedBox(height: 16.h),

              // Order Info Card
              _buildInfoCard(order),
              SizedBox(height: 16.h),

              // Items List
              _buildItemsCard(order),
              SizedBox(height: 16.h),

              // Shipping Details
              _buildShippingCard(order),
              SizedBox(height: 16.h),

              // Price Summary
              _buildPriceSummary(order),

              // Cancel Button (if cancellable)
              if (CancellationPolicy.canCancel(order.status)) ...[
                SizedBox(height: 20.h),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (context) => CancelOrderDialog(
                          orderId: order.id,
                          onSuccess: () {
                            ref.invalidate(orderDetailsProvider(order.id));
                          },
                        ),
                      );
                    },
                    icon: const Icon(Icons.cancel_outlined),
                    label: Text(
                      'إلغاء الطلب',
                      style: GoogleFonts.cairo(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.errorColor,
                      side: const BorderSide(
                          color: AppColors.errorColor, width: 2),
                      padding: EdgeInsets.symmetric(vertical: 14.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                  ),
                ),
              ],

              // Rate Button (for delivered orders)
              if (order.status == 'delivered') ...[
                SizedBox(height: 20.h),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _showReviewSheet(context, order),
                    icon: const Icon(Icons.star_rounded),
                    label: Text(
                      'قيّم طلبك',
                      style: GoogleFonts.cairo(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFB800),
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(vertical: 14.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
              ],

              // F14: Contact Seller button (always visible for non-cancelled orders)
              if (order.status != 'cancelled') ...[
                SizedBox(height: 12.h),
                SizedBox(
                  width: double.infinity,
                  child: _ContactSellerButton(order: order, ref: ref),
                ),
              ],

              SizedBox(height: 20.h),
            ],
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(
            color: AppColors.primary500,
          ),
        ),
        error: (error, stack) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline,
                  size: 64, color: AppColors.errorColor),
              SizedBox(height: 16.h),
              Text(
                'حدث خطأ في تحميل تفاصيل الطلب',
                style: GoogleFonts.cairo(
                  fontSize: 16.sp,
                  color: AppColors.neutral600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCard(Order order) {
    final colorHex = order.statusColor.replaceAll('#', '');
    final statusColor = Color(int.parse('FF$colorHex', radix: 16));

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'طلب #${order.id.substring(0, 8)}',
                style: GoogleFonts.cairo(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Text(
                  order.statusDisplayAr,
                  style: GoogleFonts.cairo(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          _buildInfoRow(
            Icons.calendar_today,
            'تاريخ الطلب',
            order.createdAt != null
                ? DateFormat('yyyy/MM/dd - hh:mm a', 'ar')
                    .format(order.createdAt!)
                : 'غير معروف',
          ),
          if (order.storeName != null && order.storeName!.isNotEmpty) ...[
            SizedBox(height: 8.h),
            _buildInfoRow(
              Icons.storefront_outlined,
              'المتجر',
              order.storeName!,
            ),
          ],
          if (order.notes != null && order.notes!.isNotEmpty) ...[
            SizedBox(height: 8.h),
            _buildInfoRow(
              Icons.note_outlined,
              'ملاحظات',
              order.notes!,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildItemsCard(Order order) {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'المنتجات',
            style: GoogleFonts.cairo(
              fontSize: 16.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 12.h),
          ...order.items.map((item) => _buildOrderItem(item)),
        ],
      ),
    );
  }

  Widget _buildOrderItem(OrderItem item) {
    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: AppColors.neutral50,
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Row(
        children: [
          // Product Image
          ClipRRect(
            borderRadius: BorderRadius.circular(8.r),
            child: item.image != null
                ? CachedNetworkImage(
                    imageUrl: item.image!,
                    width: 60,
                    height: 60,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      color: AppColors.neutral200,
                      child: const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                    errorWidget: (context, url, error) => Container(
                      color: AppColors.neutral200,
                      child: const Icon(Icons.image_not_supported,
                          color: AppColors.neutral400),
                    ),
                  )
                : Container(
                    width: 60,
                    height: 60,
                    color: AppColors.neutral200,
                    child: const Icon(Icons.image_not_supported,
                        color: AppColors.neutral400),
                  ),
          ),
          SizedBox(width: 12.w),

          // Product Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: GoogleFonts.cairo(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: 4.h),
                if (item.color != null || item.size != null)
                  Text(
                    [
                      if (item.color != null) 'اللون: ${item.color}',
                      if (item.size != null) 'المقاس: ${item.size}',
                    ].join(' • '),
                    style: GoogleFonts.cairo(
                      fontSize: 12.sp,
                      color: AppColors.neutral600,
                    ),
                  ),
                SizedBox(height: 4.h),
                Row(
                  children: [
                    Text(
                      '${item.price.toStringAsFixed(2)} د.ا',
                      style: GoogleFonts.cairo(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryColor,
                      ),
                    ),
                    Text(
                      ' × ${item.quantity}',
                      style: GoogleFonts.cairo(
                        fontSize: 13.sp,
                        color: AppColors.neutral600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Total
          Text(
            '${item.total.toStringAsFixed(2)} د.ا',
            style: GoogleFonts.cairo(
              fontSize: 14.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.neutral900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShippingCard(Order order) {
    final shipping = order.shippingDetails;
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'معلومات الشحن',
            style: GoogleFonts.cairo(
              fontSize: 16.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 12.h),
          _buildInfoRow(Icons.person_outline, 'الاسم', shipping.fullName),
          SizedBox(height: 8.h),
          _buildInfoRow(Icons.phone_outlined, 'الهاتف', shipping.phoneNumber),
          SizedBox(height: 8.h),
          _buildInfoRow(
              Icons.location_city_outlined, 'المحافظة', shipping.governorate),
          SizedBox(height: 8.h),
          _buildInfoRow(
              Icons.location_on_outlined, 'العنوان', shipping.detailedAddress),
        ],
      ),
    );
  }

  Widget _buildPriceSummary(Order order) {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'المجموع الكلي',
                style: GoogleFonts.cairo(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${order.totalPrice.toStringAsFixed(2)} ${order.currency}',
                style: GoogleFonts.cairo(
                  fontSize: 20.sp,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primaryColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showReviewSheet(BuildContext context, Order order) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.55,
        minChildSize: 0.4,
        maxChildSize: 0.92,
        builder: (ctx, scrollController) => Container(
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
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20.w),
                child: Row(
                  children: [
                    const Icon(Icons.star_rounded,
                        color: Color(0xFFFFB800), size: 24),
                    SizedBox(width: 8.w),
                    Text(
                      'قيّم منتجات طلبك',
                      style: GoogleFonts.cairo(
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF1E293B),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 4.h),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20.w),
                child: Text(
                  'اضغط على "قيّم" بجانب كل منتج لإضافة تقييمك',
                  style: GoogleFonts.cairo(
                    fontSize: 13.sp,
                    color: const Color(0xFF64748B),
                  ),
                ),
              ),
              const Divider(height: 24),
              Expanded(
                child: ListView.separated(
                  controller: scrollController,
                  padding:
                      EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                  itemCount: order.items.length,
                  separatorBuilder: (_, __) => SizedBox(height: 10.h),
                  itemBuilder: (ctx2, i) {
                    final item = order.items[i];
                    return Container(
                      padding: EdgeInsets.all(12.w),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14.r),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: [
                          // Thumbnail
                          if (item.image != null)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8.r),
                              child: Image.network(
                                item.image!,
                                width: 52,
                                height: 52,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  width: 52,
                                  height: 52,
                                  color: const Color(0xFFE2E8F0),
                                  child: const Icon(Icons.image_not_supported,
                                      size: 20, color: Color(0xFF94A3B8)),
                                ),
                              ),
                            ),
                          SizedBox(width: 12.w),
                          // Name
                          Expanded(
                            child: Text(
                              item.name,
                              style: GoogleFonts.cairo(
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          SizedBox(width: 8.w),
                          // Rate button
                          ElevatedButton(
                            onPressed: () {
                              Navigator.pop(ctx);
                              showDialog(
                                context: context,
                                builder: (_) => SubmitReviewDialog(
                                  orderId: order.id,
                                  productId: item.productId,
                                  storeId: order.shopId,
                                  productName: item.name,
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFFFB800),
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.symmetric(
                                  horizontal: 14.w, vertical: 8.h),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10.r),
                              ),
                              elevation: 0,
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              'قيّم',
                              style: GoogleFonts.cairo(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              SizedBox(height: 20.h),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.neutral500),
        SizedBox(width: 8.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.cairo(
                  fontSize: 12.sp,
                  color: AppColors.neutral600,
                ),
              ),
              Text(
                value,
                style: GoogleFonts.cairo(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// F14: تواصل مع البائع — starts or resumes a chat linked to an order
// ─────────────────────────────────────────────────────────────────────────────
class _ContactSellerButton extends ConsumerStatefulWidget {
  final Order order;
  final WidgetRef ref;
  const _ContactSellerButton({required this.order, required this.ref});

  @override
  ConsumerState<_ContactSellerButton> createState() =>
      _ContactSellerButtonState();
}

class _ContactSellerButtonState extends ConsumerState<_ContactSellerButton> {
  bool _loading = false;

  Future<void> _startChat() async {
    setState(() => _loading = true);
    try {
      final storeResult = await ref
          .read(storeRepositoryProvider)
          .getStoreById(widget.order.shopId);

      final storeData = storeResult.fold((_) => <String, dynamic>{}, (d) => d);
      final inner = storeData['store'] as Map<String, dynamic>? ?? storeData;
      final ownerId =
          (inner['owner_uid'] ?? inner['owner_id'] ?? inner['ownerId'] ?? '')
              .toString();

      if (ownerId.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content:
                  Text('تعذّر الاتصال بالبائع', style: GoogleFonts.cairo()),
              backgroundColor: AppColors.error500,
            ),
          );
        }
        return;
      }

      final res = await ref.read(chatApiProvider).startChatWithOrder(
            user2Id: ownerId,
            orderId: widget.order.id,
          );
      final chatId = res['chat_id'].toString();

      if (mounted) {
        context.push(
          '/chat/$chatId',
          extra: {
            'title': widget.order.storeName ?? 'البائع',
            'recipientId': ownerId,
          },
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل بدء المحادثة: $e', style: GoogleFonts.cairo()),
            backgroundColor: AppColors.error500,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: _loading ? null : _startChat,
      icon: _loading
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.chat_bubble_outline),
      label: Text(
        'تواصل مع البائع',
        style: GoogleFonts.cairo(fontSize: 15.sp, fontWeight: FontWeight.w700),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primaryColor,
        side: const BorderSide(color: AppColors.primaryColor, width: 1.5),
        padding: EdgeInsets.symmetric(vertical: 14.h),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
        ),
      ),
    );
  }
}
