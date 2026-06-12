import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../core/models/coupon_model.dart';
import '../../core/providers/api_providers.dart';
import '../../core/theme/app_colors.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class MerchantCouponsScreen extends ConsumerStatefulWidget {
  final String storeId;

  const MerchantCouponsScreen({super.key, required this.storeId});

  @override
  ConsumerState<MerchantCouponsScreen> createState() =>
      _MerchantCouponsScreenState();
}

class _MerchantCouponsScreenState extends ConsumerState<MerchantCouponsScreen> {
  List<Coupon> _coupons = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCoupons();
  }

  Future<void> _loadCoupons() async {
    setState(() => _isLoading = true);
    final api = ref.read(couponsApiProvider);
    final coupons = await api.getStoreCoupons(widget.storeId);
    if (mounted) {
      setState(() {
        _coupons = coupons;
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteCoupon(Coupon coupon) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
          title: Text('حذف الكوبون',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
          content: Text(
            'هل تريد حذف الكوبون "${coupon.code}"؟',
            style: GoogleFonts.cairo(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text('إلغاء',
                  style: GoogleFonts.cairo(color: AppColors.neutral500)),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error500,
              ),
              child: Text('حذف', style: GoogleFonts.cairo(color: Colors.white)),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      final api = ref.read(couponsApiProvider);
      final success = await api.deleteCoupon(coupon.id);
      if (success) {
        _loadCoupons();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('تم حذف الكوبون', style: GoogleFonts.cairo()),
              backgroundColor: AppColors.success500,
            ),
          );
        }
      }
    }
  }

  Future<void> _toggleCoupon(Coupon coupon) async {
    final api = ref.read(couponsApiProvider);
    final success = await api.toggleCoupon(coupon.id);
    if (success) _loadCoupons();
  }

  void _showCreateDialog() {
    final codeController = TextEditingController();
    final valueController = TextEditingController();
    final minOrderController = TextEditingController(text: '0');
    final maxUsesController = TextEditingController(text: '0');
    String selectedType = 'percentage';
    bool isCreating = false;
    DateTime? startsAt;
    DateTime? endsAt;

    String fmt(DateTime? dt) => dt == null
        ? ''
        : '${dt.year}/${dt.month.toString().padLeft(2, '0')}/${dt.day.toString().padLeft(2, '0')}';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20.r)),
            title: Text(
              'إنشاء كوبون جديد',
              style: GoogleFonts.cairo(
                fontSize: 18.sp,
                fontWeight: FontWeight.w800,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Code
                  TextField(
                    controller: codeController,
                    textAlign: TextAlign.center,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      labelText: 'كود الكوبون',
                      labelStyle: GoogleFonts.cairo(),
                      hintText: 'مثال: WELCOME10',
                      hintStyle: GoogleFonts.cairo(color: AppColors.neutral300),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2,
                    ),
                  ),
                  SizedBox(height: 14.h),

                  // Type
                  DropdownButtonFormField<String>(
                    initialValue: selectedType,
                    decoration: InputDecoration(
                      labelText: 'نوع الخصم',
                      labelStyle: GoogleFonts.cairo(),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'percentage',
                        child:
                            Text('نسبة مئوية (%)', style: GoogleFonts.cairo()),
                      ),
                      DropdownMenuItem(
                        value: 'fixed',
                        child:
                            Text('مبلغ ثابت (د.أ)', style: GoogleFonts.cairo()),
                      ),
                    ],
                    onChanged: (v) => setDialogState(() => selectedType = v!),
                  ),
                  SizedBox(height: 14.h),

                  // Value
                  TextField(
                    controller: valueController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: selectedType == 'percentage'
                          ? 'النسبة (%)'
                          : 'المبلغ (د.أ)',
                      labelStyle: GoogleFonts.cairo(),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                    style: GoogleFonts.cairo(),
                  ),
                  SizedBox(height: 14.h),

                  // Min Order
                  TextField(
                    controller: minOrderController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'الحد الأدنى للطلب (د.أ)',
                      labelStyle: GoogleFonts.cairo(),
                      hintText: '0 = بدون حد أدنى',
                      hintStyle: GoogleFonts.cairo(color: AppColors.neutral300),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                    style: GoogleFonts.cairo(),
                  ),
                  SizedBox(height: 14.h),

                  // Max Uses
                  TextField(
                    controller: maxUsesController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'الحد الأقصى للاستخدام',
                      labelStyle: GoogleFonts.cairo(),
                      hintText: '0 = غير محدود',
                      hintStyle: GoogleFonts.cairo(color: AppColors.neutral300),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                    style: GoogleFonts.cairo(),
                  ),
                  SizedBox(height: 14.h),

                  // F12: Start Date
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: startsAt ?? DateTime.now(),
                              firstDate: DateTime.now()
                                  .subtract(const Duration(days: 1)),
                              lastDate: DateTime(2030),
                            );
                            if (picked != null) {
                              setDialogState(() => startsAt = picked);
                            }
                          },
                          icon: const Icon(Icons.calendar_today_outlined,
                              size: 18),
                          label: Text(
                            startsAt == null
                                ? 'تاريخ البدء (اختياري)'
                                : 'يبدأ: ${fmt(startsAt)}',
                            style: GoogleFonts.cairo(fontSize: 12.sp),
                          ),
                        ),
                      ),
                      if (startsAt != null) ...[
                        SizedBox(width: 8.w),
                        IconButton(
                          onPressed: () =>
                              setDialogState(() => startsAt = null),
                          icon: const Icon(Icons.close,
                              size: 18, color: AppColors.neutral400),
                        )
                      ],
                    ],
                  ),
                  SizedBox(height: 8.h),

                  // F12: End Date
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: endsAt ??
                                  DateTime.now().add(const Duration(days: 7)),
                              firstDate: DateTime.now(),
                              lastDate: DateTime(2030),
                            );
                            if (picked != null) {
                              setDialogState(() => endsAt = picked);
                            }
                          },
                          icon: const Icon(Icons.event_outlined, size: 18),
                          label: Text(
                            endsAt == null
                                ? 'تاريخ الانتهاء (اختياري)'
                                : 'ينتهي: ${fmt(endsAt)}',
                            style: GoogleFonts.cairo(fontSize: 12.sp),
                          ),
                        ),
                      ),
                      if (endsAt != null) ...[
                        SizedBox(width: 8.w),
                        IconButton(
                          onPressed: () => setDialogState(() => endsAt = null),
                          icon: const Icon(Icons.close,
                              size: 18, color: AppColors.neutral400),
                        )
                      ],
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('إلغاء',
                    style: GoogleFonts.cairo(color: AppColors.neutral500)),
              ),
              ElevatedButton(
                onPressed: isCreating
                    ? null
                    : () async {
                        if (codeController.text.trim().isEmpty ||
                            valueController.text.trim().isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('يرجى ملء جميع الحقول المطلوبة',
                                  style: GoogleFonts.cairo()),
                              backgroundColor: AppColors.error500,
                            ),
                          );
                          return;
                        }

                        setDialogState(() => isCreating = true);

                        final api = ref.read(couponsApiProvider);
                        final result = await api.createCoupon(
                          code: codeController.text.trim(),
                          type: selectedType,
                          value:
                              double.tryParse(valueController.text.trim()) ?? 0,
                          minOrder:
                              double.tryParse(minOrderController.text.trim()) ??
                                  0,
                          maxUses:
                              int.tryParse(maxUsesController.text.trim()) ?? 0,
                          startsAt: startsAt?.toIso8601String(),
                          endsAt: endsAt?.toIso8601String(),
                        );

                        if (context.mounted) {
                          Navigator.pop(context);
                        }

                        if (result['id'] != null) {
                          _loadCoupons();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('تم إنشاء الكوبون! 🎉',
                                    style: GoogleFonts.cairo()),
                                backgroundColor: AppColors.success500,
                              ),
                            );
                          }
                        } else {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                    result['detail'] ?? 'فشل في إنشاء الكوبون',
                                    style: GoogleFonts.cairo()),
                                backgroundColor: AppColors.error500,
                              ),
                            );
                          }
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary500,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                ),
                child: isCreating
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : Text('إنشاء',
                        style: GoogleFonts.cairo(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        )),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.neutral50,
        appBar: AppBar(
          title: Text(
            'إدارة الكوبونات',
            style: GoogleFonts.cairo(fontWeight: FontWeight.w700),
          ),
          centerTitle: true,
          backgroundColor: Colors.white,
          elevation: 0,
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _showCreateDialog,
          backgroundColor: AppColors.primary500,
          icon: const Icon(Icons.add, color: Colors.white),
          label: Text(
            'كوبون جديد',
            style: GoogleFonts.cairo(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _coupons.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.confirmation_number_outlined,
                            size: 64, color: AppColors.neutral300),
                        SizedBox(height: 16.h),
                        Text(
                          'لا توجد كوبونات بعد',
                          style: GoogleFonts.cairo(
                            fontSize: 16.sp,
                            color: AppColors.neutral400,
                          ),
                        ),
                        SizedBox(height: 8.h),
                        Text(
                          'أنشئ كوبون لجذب المزيد من العملاء!',
                          style: GoogleFonts.cairo(
                            fontSize: 13.sp,
                            color: AppColors.neutral400,
                          ),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadCoupons,
                    child: ListView.builder(
                      padding: EdgeInsets.all(16.w),
                      itemCount: _coupons.length,
                      itemBuilder: (context, index) {
                        final coupon = _coupons[index];
                        return _buildCouponCard(coupon);
                      },
                    ),
                  ),
      ),
    );
  }

  Widget _buildCouponCard(Coupon coupon) {
    final isActive = coupon.active && !coupon.isExpired && !coupon.isUsedUp;

    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: isActive ? AppColors.primary100 : AppColors.neutral200,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(
              children: [
                Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                  decoration: BoxDecoration(
                    color:
                        isActive ? AppColors.primary50 : AppColors.neutral100,
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Text(
                    coupon.code,
                    style: GoogleFonts.cairo(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w800,
                      color: isActive
                          ? AppColors.primary600
                          : AppColors.neutral400,
                      letterSpacing: 2,
                    ),
                  ),
                ),
                const Spacer(),
                _buildStatusChip(coupon.scheduleStatus),
              ],
            ),
            SizedBox(height: 12.h),

            // Details
            Row(
              children: [
                _infoChip(Icons.local_offer_outlined, coupon.valueLabel),
                SizedBox(width: 10.w),
                _infoChip(Icons.shopping_cart_outlined,
                    'حد أدنى: ${coupon.minOrder} د.أ'),
                SizedBox(width: 10.w),
                _infoChip(
                    Icons.people_outline,
                    coupon.maxUses > 0
                        ? '${coupon.usedCount}/${coupon.maxUses}'
                        : '${coupon.usedCount} استخدام'),
              ],
            ),
            SizedBox(height: 12.h),

            // Actions
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () => _toggleCoupon(coupon),
                  icon: Icon(
                    coupon.active
                        ? Icons.pause_circle_outline
                        : Icons.play_circle_outline,
                    size: 18,
                  ),
                  label: Text(
                    coupon.active ? 'تعطيل' : 'تفعيل',
                    style: GoogleFonts.cairo(fontSize: 12.sp),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.neutral600,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _deleteCoupon(coupon),
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: Text(
                    'حذف',
                    style: GoogleFonts.cairo(fontSize: 12.sp),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.error500,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoChip(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.neutral400),
        SizedBox(width: 4.w),
        Flexible(
          child: Text(
            text,
            style: GoogleFonts.cairo(
              fontSize: 11.sp,
              color: AppColors.neutral500,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  /// F12: Status badge — 🟢 نشط / 🟡 قادم / 🔴 منتهي
  Widget _buildStatusChip(String status) {
    final (label, color) = switch (status) {
      'active' => ('🟢 نشط', AppColors.success500),
      'scheduled' => ('🟡 قادم', const Color(0xFFF59E0B)),
      'expired' => ('🔴 منتهي', AppColors.error500),
      'used_up' => ('🔴 مستنفذ', AppColors.error500),
      _ => ('⚫ معطل', AppColors.neutral400),
    };
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6.r),
      ),
      child: Text(
        label,
        style: GoogleFonts.cairo(
          fontSize: 11.sp,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
