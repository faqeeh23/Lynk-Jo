// lib/features/admin/admin_coupon_compensation_screen.dart
// Admin view: which stores are owed compensation from global referral coupon discounts.

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import 'presentation/providers/admin_repository_provider.dart';

// ─── Provider ────────────────────────────────────────────────────────────────

final _compensationProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final result = await ref.read(adminRepositoryProvider).getCouponCompensations();
  return result.fold((f) => throw Exception(f.message), (v) => v);
});

// ─── Screen ──────────────────────────────────────────────────────────────────

class AdminCouponCompensationScreen extends ConsumerWidget {
  const AdminCouponCompensationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_compensationProvider);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.backgroundColor,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const HeroIcon(HeroIcons.arrowRight, size: 22),
            onPressed: () => context.pop(),
          ),
          title: Text(
            'تعويضات المتاجر',
            style: GoogleFonts.cairo(
              fontSize: 18.sp,
              fontWeight: FontWeight.bold,
              color: AppColors.neutral900,
            ),
          ),
          actions: [
            IconButton(
              icon: const HeroIcon(HeroIcons.arrowPath, size: 20),
              onPressed: () => ref.invalidate(_compensationProvider),
              tooltip: 'تحديث',
            ),
          ],
        ),
        body: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: Text(
              e.toString(),
              style: GoogleFonts.cairo(color: AppColors.errorColor),
            ),
          ),
          data: (stores) {
            final totalOwed = stores.fold<double>(
              0.0,
              (sum, s) => sum + ((s['amount_owed'] as num?)?.toDouble() ?? 0.0),
            );

            if (stores.isEmpty) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const HeroIcon(HeroIcons.checkCircle,
                        size: 64, color: AppColors.successColor),
                    SizedBox(height: 16.h),
                    Text(
                      'لا توجد ديون معلّقة للمتاجر',
                      style: GoogleFonts.cairo(
                        fontSize: 16.sp,
                        color: AppColors.neutral600,
                      ),
                    ),
                  ],
                ),
              );
            }

            return Column(
              children: [
                // ── Total Banner ──
                Container(
                  width: double.infinity,
                  margin: EdgeInsets.all(16.w),
                  padding: EdgeInsets.all(20.w),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFF6B6B), Color(0xFFEE5A24)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20.r),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.red.withValues(alpha: 0.3),
                        blurRadius: 15,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(10.w),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const HeroIcon(
                          HeroIcons.banknotes,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      SizedBox(width: 16.w),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'إجمالي المبالغ المستحقة',
                            style: GoogleFonts.cairo(
                              fontSize: 12.sp,
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                          Text(
                            '${totalOwed.toStringAsFixed(2)} د.أ',
                            style: GoogleFonts.cairo(
                              fontSize: 24.sp,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // ── Store List ──
                Expanded(
                  child: ListView.builder(
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    itemCount: stores.length,
                    itemBuilder: (ctx, i) {
                      final store = stores[i];
                      return _StoreCompensationCard(
                        store: store,
                        onMarked: () => ref.invalidate(_compensationProvider),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ─── Store Card ──────────────────────────────────────────────────────────────

class _StoreCompensationCard extends ConsumerStatefulWidget {
  final Map<String, dynamic> store;
  final VoidCallback onMarked;

  const _StoreCompensationCard({required this.store, required this.onMarked});

  @override
  ConsumerState<_StoreCompensationCard> createState() =>
      _StoreCompensationCardState();
}

class _StoreCompensationCardState
    extends ConsumerState<_StoreCompensationCard> {
  bool _marking = false;
  bool _expanded = false;

  Future<void> _markCompensated() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
          title: Text('تأكيد التعويض',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
          content: Text(
            'هل عوّضت متجر "${widget.store['store_name']}" بمبلغ '
            '${(widget.store['total_discount'] as num).toStringAsFixed(2)} د.أ؟',
            style: GoogleFonts.cairo(),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('لا', style: GoogleFonts.cairo())),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.successColor),
              child: Text('نعم، تم الدفع',
                  style: GoogleFonts.cairo(color: Colors.white)),
            ),
          ],
        ),
      ),
    );

    if (confirm != true) return;

    setState(() => _marking = true);
    try {
      final result = await ref
          .read(adminRepositoryProvider)
          .updateCouponCompensation(
            widget.store['store_id']?.toString() ?? '',
            {'status': 'compensated'},
          );
      if (mounted) {
        result.fold(
          (f) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('حدث خطأ: ${f.message}', style: GoogleFonts.cairo()),
            backgroundColor: AppColors.errorColor,
          )),
          (_) => widget.onMarked(),
        );
      }
    } finally {
      if (mounted) setState(() => _marking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final records =
        (widget.store['records'] as List? ?? []).cast<Map<String, dynamic>>();

    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // ── Header ──
          InkWell(
            borderRadius: BorderRadius.circular(16.r),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: EdgeInsets.all(16.w),
              child: Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(10.w),
                    decoration: const BoxDecoration(
                      color: Color(0xFFFFF3E0),
                      shape: BoxShape.circle,
                    ),
                    child: const HeroIcon(HeroIcons.buildingStorefront,
                        color: Color(0xFFE65100), size: 22),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.store['store_name'] as String? ??
                              widget.store['store_id'] as String,
                          style: GoogleFonts.cairo(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.bold,
                              color: AppColors.neutral900),
                        ),
                        Text(
                          '${widget.store['usage_count']} استخدام',
                          style: GoogleFonts.cairo(
                              fontSize: 11.sp, color: AppColors.neutral500),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${(widget.store['total_discount'] as num).toStringAsFixed(2)} د.أ',
                        style: GoogleFonts.cairo(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w900,
                          color: AppColors.errorColor,
                        ),
                      ),
                      HeroIcon(
                        _expanded ? HeroIcons.chevronUp : HeroIcons.chevronDown,
                        size: 16,
                        color: AppColors.neutral400,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // ── Records (expandable) ──
          if (_expanded) ...[
            const Divider(height: 1, color: AppColors.neutral100),
            ...records.map((r) => Padding(
                  padding:
                      EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r['coupon_code'] as String? ?? '',
                              style: GoogleFonts.cairo(
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.neutral700)),
                          Text(
                            (r['used_at'] as String? ?? '').isNotEmpty
                                ? (r['used_at'] as String).substring(0, 10)
                                : '—',
                            style: GoogleFonts.cairo(
                                fontSize: 10.sp, color: AppColors.neutral400),
                          ),
                        ],
                      ),
                      Text(
                        '${(r['discount_amount'] as num? ?? 0).toStringAsFixed(2)} د.أ',
                        style: GoogleFonts.cairo(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.bold,
                            color: AppColors.errorColor),
                      ),
                    ],
                  ),
                )),
          ],

          // ── Action ──
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _marking ? null : _markCompensated,
                icon: _marking
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const HeroIcon(HeroIcons.checkCircle,
                        size: 18, color: Colors.white),
                label: Text('تم الدفع للمتجر',
                    style: GoogleFonts.cairo(
                        fontWeight: FontWeight.bold, color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.successColor,
                  padding: EdgeInsets.symmetric(vertical: 12.h),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
