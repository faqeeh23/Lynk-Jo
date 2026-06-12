// lib/features/merchant/merchant_subscription_screen.dart
// Subscription management page for store owners — Premium Studio-Style

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../core/theme/app_colors.dart';
import '../../core/providers/auth_provider.dart';
import 'presentation/providers/merchant_repository_provider.dart';
import 'package:url_launcher/url_launcher.dart';

class MerchantSubscriptionScreen extends ConsumerStatefulWidget {
  const MerchantSubscriptionScreen({super.key});

  @override
  ConsumerState<MerchantSubscriptionScreen> createState() =>
      _MerchantSubscriptionScreenState();
}

class _MerchantSubscriptionScreenState
    extends ConsumerState<MerchantSubscriptionScreen> {
  Map<String, dynamic>? _subData;
  bool _loading = true;
  String? _error;
  bool _renewing = false;

  @override
  void initState() {
    super.initState();
    _fetchSubscription();
  }

  Future<void> _fetchSubscription() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final storeId = ref.read(currentStoreIdProvider);
    if (storeId == null) {
      setState(() {
        _error = 'لم يتم العثور على متجر مرتبط بحسابك';
        _loading = false;
      });
      return;
    }
    final result =
        await ref.read(merchantRepositoryProvider).getSubscription(storeId);
    result.fold(
      (f) => setState(() {
        _error = f.message;
        _loading = false;
      }),
      (data) => setState(() {
        _subData = data;
        _loading = false;
      }),
    );
  }

  Future<void> _requestRenewal() async {
    final storeId = ref.read(currentStoreIdProvider);
    if (storeId == null) return;

    setState(() => _renewing = true);
    final result =
        await ref.read(merchantRepositoryProvider).renewSubscription(storeId);
    if (mounted) {
      result.fold(
        (f) => ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل إرسال طلب التجديد ❌', style: GoogleFonts.cairo()),
            backgroundColor: AppColors.errorColor,
          ),
        ),
        (_) => ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تم إرسال طلب التجديد بنجاح ✅',
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
            backgroundColor: AppColors.successColor,
          ),
        ),
      );
    }
    if (mounted) setState(() => _renewing = false);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF3F4F6),
        body: SafeArea(
          child: RefreshIndicator(
            onRefresh: _fetchSubscription,
            color: AppColors.primaryColor,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                // Header
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 0),
                    child: _buildHeader(),
                  ),
                ),
                SliverToBoxAdapter(child: SizedBox(height: 24.h)),
                // Content
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20.w),
                    child: _loading
                        ? _buildLoading()
                        : _error != null
                            ? _buildError()
                            : _buildContent(),
                  ),
                ),
                SliverToBoxAdapter(child: SizedBox(height: 40.h)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: IconButton(
            icon: const HeroIcon(HeroIcons.arrowRight, size: 20),
            color: AppColors.neutral800,
            onPressed: () => context.pop(),
          ),
        ),
        SizedBox(width: 16.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'إدارة الاشتراك',
                style: GoogleFonts.cairo(
                  fontSize: 20.sp,
                  fontWeight: FontWeight.w900,
                  color: AppColors.neutral900,
                ),
              ),
              Text(
                'عرض حالة الاشتراك وطلب التجديد',
                style: GoogleFonts.cairo(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w500,
                  color: AppColors.neutral500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLoading() {
    return Column(
      children: [
        SizedBox(height: 80.h),
        const CircularProgressIndicator(color: AppColors.primaryColor),
        SizedBox(height: 16.h),
        Text(
          'جاري تحميل بيانات الاشتراك...',
          style: GoogleFonts.cairo(color: AppColors.neutral500),
        ),
      ],
    );
  }

  Widget _buildError() {
    return Container(
      padding: EdgeInsets.all(32.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Column(
        children: [
          Icon(Icons.error_outline,
              size: 48, color: AppColors.errorColor.withValues(alpha: 0.7)),
          SizedBox(height: 16.h),
          Text(
            _error!,
            textAlign: TextAlign.center,
            style:
                GoogleFonts.cairo(fontSize: 14.sp, color: AppColors.neutral700),
          ),
          SizedBox(height: 20.h),
          ElevatedButton.icon(
            onPressed: _fetchSubscription,
            icon: const Icon(Icons.refresh, size: 18),
            label: Text('إعادة المحاولة',
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    final data = _subData!;
    final status = data['subscription_status'] ?? 'active';
    final package = data['package'] ?? 'standard';
    final daysRemaining = data['days_remaining'];
    final isLifetime = data['is_lifetime'] == true;
    final subEnd = data['subscription_end'];
    final durationMonths = data['subscription_duration_months'];

    return Column(
      children: [
        // ── Status Card ──
        _buildStatusCard(status, isLifetime),
        SizedBox(height: 16.h),

        // ── Package Card ──
        _buildPackageCard(package, durationMonths),
        SizedBox(height: 16.h),

        // ── Progress / Days Remaining ──
        if (!isLifetime) ...[
          _buildDaysCard(daysRemaining, durationMonths, subEnd, status),
          SizedBox(height: 24.h),
        ],

        // ── Renewal Section ──
        if (status != 'active' ||
            (daysRemaining != null && daysRemaining <= 7)) ...[
          _buildCallToRenewCard(),
          SizedBox(height: 12.h),
          _buildRenewalButton(status),
        ],
      ],
    );
  }

  Widget _buildStatusCard(String status, bool isLifetime) {
    final configs = {
      'active': (
        icon: Icons.check_circle,
        label: 'نشط',
        color: const Color(0xFF10B981),
        bgColor: const Color(0xFFD1FAE5),
        description:
            isLifetime ? 'اشتراك مدى الحياة' : 'اشتراكك فعال ويعمل بشكل طبيعي',
      ),
      'grace_period': (
        icon: Icons.warning_amber_rounded,
        label: 'فترة سماح',
        color: const Color(0xFFF59E0B),
        bgColor: const Color(0xFFFEF3C7),
        description: 'انتهى اشتراكك. لديك يومين قبل إخفاء المتجر',
      ),
      'inactive': (
        icon: Icons.block,
        label: 'غير نشط',
        color: const Color(0xFFEF4444),
        bgColor: const Color(0xFFFEE2E2),
        description: 'متجرك مخفي من التطبيق. قم بالتجديد لإعادة تفعيله',
      ),
    };
    final config = configs[status] ?? configs['active']!;

    return Container(
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: config.bgColor,
              borderRadius: BorderRadius.circular(16.r),
            ),
            child: Icon(config.icon, color: config.color, size: 28),
          ),
          SizedBox(width: 16.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'حالة الاشتراك',
                      style: GoogleFonts.cairo(
                        fontSize: 13.sp,
                        color: AppColors.neutral500,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                      decoration: BoxDecoration(
                        color: config.bgColor,
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: Text(
                        config.label,
                        style: GoogleFonts.cairo(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w800,
                          color: config.color,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 4.h),
                Text(
                  config.description,
                  style: GoogleFonts.cairo(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.neutral700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPackageCard(String package, dynamic durationMonths) {
    final pkgConfigs = {
      'standard': (
        label: 'أساسي',
        gradient: const LinearGradient(
          colors: [Color(0xFF94A3B8), Color(0xFF64748B)],
        ),
      ),
      'pro': (
        label: 'برو',
        gradient: const LinearGradient(
          colors: [Color(0xFF93d5e3), Color(0xFF6bb8ca)],
        ),
      ),
      'premium': (
        label: 'بريميوم',
        gradient: const LinearGradient(
          colors: [Color(0xFFFFD54F), Color(0xFFFFA000)],
        ),
      ),
    };
    final config = pkgConfigs[package] ?? pkgConfigs['standard']!;

    final durationLabel = durationMonths != null
        ? '$durationMonths ${(durationMonths as int) == 1 ? 'شهر' : (durationMonths <= 10 ? 'أشهر' : 'شهر')}'
        : '—';

    return Container(
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
            decoration: BoxDecoration(
              gradient: config.gradient,
              borderRadius: BorderRadius.circular(14.r),
            ),
            child: Text(
              config.label,
              style: GoogleFonts.cairo(
                fontSize: 14.sp,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
          SizedBox(width: 16.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'الباقة الحالية',
                  style: GoogleFonts.cairo(
                    fontSize: 13.sp,
                    color: AppColors.neutral500,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  'مدة الاشتراك: $durationLabel',
                  style: GoogleFonts.cairo(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.neutral800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDaysCard(dynamic daysRemaining, dynamic durationMonths,
      dynamic subEnd, String status) {
    final days = (daysRemaining is int) ? daysRemaining : 0;
    final totalDays = (durationMonths is int) ? (durationMonths * 30) : 30;
    final progress = totalDays > 0 ? (days / totalDays).clamp(0.0, 1.0) : 0.0;

    // Determine color based on remaining days
    Color progressColor;
    if (days > 7) {
      progressColor = const Color(0xFF10B981);
    } else if (days > 3) {
      progressColor = const Color(0xFFF59E0B);
    } else {
      progressColor = const Color(0xFFEF4444);
    }

    return Container(
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'الأيام المتبقية',
                style: GoogleFonts.cairo(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.neutral700,
                ),
              ),
              Text(
                status == 'inactive' ? '0' : '$days يوم',
                style: GoogleFonts.cairo(
                  fontSize: 22.sp,
                  fontWeight: FontWeight.w900,
                  color: progressColor,
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          ClipRRect(
            borderRadius: BorderRadius.circular(6.r),
            child: LinearProgressIndicator(
              value: status == 'inactive' ? 0 : progress,
              backgroundColor: AppColors.neutral100,
              valueColor: AlwaysStoppedAnimation(progressColor),
              minHeight: 10,
            ),
          ),
          SizedBox(height: 12.h),
          if (subEnd != null)
            Row(
              children: [
                const HeroIcon(HeroIcons.calendar,
                    size: 16, color: AppColors.neutral400),
                SizedBox(width: 6.w),
                Text(
                  'تاريخ الانتهاء: ${_formatDate(subEnd)}',
                  style: GoogleFonts.cairo(
                    fontSize: 12.sp,
                    color: AppColors.neutral500,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildCallToRenewCard() {
    // ── رقم التواصل لتجديد الاشتراك ──
    const String renewalPhone = '0790129096'; // رقم الإدارة للتجديد

    return Container(
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF059669), Color(0xFF10B981)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF059669).withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(12.w),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: const Icon(Icons.phone_in_talk,
                    color: Colors.white, size: 28),
              ),
              SizedBox(width: 14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'تجديد الاشتراك عبر الهاتف',
                      style: GoogleFonts.cairo(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'اتصل الآن للدفع وتجديد اشتراكك',
                      style: GoogleFonts.cairo(
                        fontSize: 12.sp,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 16.h),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: () async {
                final uri = Uri(scheme: 'tel', path: renewalPhone);
                if (await canLaunchUrl(uri)) {
                  await launchUrl(uri);
                }
              },
              icon: const Icon(Icons.call, size: 22),
              label: Text(
                'اتصل الآن: $renewalPhone',
                style: GoogleFonts.cairo(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w900,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF059669),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.r),
                ),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRenewalButton(String status) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton.icon(
        onPressed: _renewing ? null : _requestRenewal,
        icon: _renewing
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: AppColors.primaryColor))
            : const HeroIcon(HeroIcons.arrowPath,
                color: AppColors.primaryColor, size: 20),
        label: Text(
          status == 'inactive'
              ? 'إرسال طلب إعادة تفعيل للإدارة'
              : 'إرسال طلب تجديد للإدارة',
          style: GoogleFonts.cairo(
            fontSize: 14.sp,
            fontWeight: FontWeight.w700,
          ),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryColor,
          side:
              BorderSide(color: AppColors.primaryColor.withValues(alpha: 0.3)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14.r),
          ),
        ),
      ),
    );
  }

  String _formatDate(String? isoDate) {
    if (isoDate == null) return '—';
    try {
      final date = DateTime.parse(isoDate);
      return '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}';
    } catch (_) {
      return isoDate;
    }
  }
}
