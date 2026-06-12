import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../core/theme/app_colors.dart';
import '../auth/presentation/providers/auth_repository_provider.dart';

// ─────────────────────────────────────────────────────────────────────────────
// F15: REFERRAL SCREEN  — points edition
// ─────────────────────────────────────────────────────────────────────────────

const _kPurple = Color(0xFF6C5CE7);
const _kPurpleD = Color(0xFF4C3CB5);
const _kGold = Color(0xFFFFD700);
const _kPoints = 300; // points needed to redeem a coupon

class ReferralScreen extends ConsumerStatefulWidget {
  const ReferralScreen({super.key});

  @override
  ConsumerState<ReferralScreen> createState() => _ReferralScreenState();
}

class _ReferralScreenState extends ConsumerState<ReferralScreen> {
  String? _myCode;
  int _totalReferrals = 0;
  int _points = 0;
  bool _isLoading = true;
  String? _error;

  // Apply-code form
  final _codeCtrl = TextEditingController();
  bool _applying = false;
  String? _applyResult;
  bool _applyOk = false;

  // Redeem
  bool _redeeming = false;

  @override
  void initState() {
    super.initState();
    _loadCode();
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  // ── API calls ──────────────────────────────────────────────────────────────

  Future<void> _loadCode() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    final result = await ref.read(authRepositoryProvider).getReferralInfo();
    if (!mounted) return;
    result.fold(
      (f) => setState(() {
        _error = f.message;
        _isLoading = false;
      }),
      (data) => setState(() {
        _myCode = data['referral_code']?.toString();
        _totalReferrals = (data['total_referrals'] as num?)?.toInt() ?? 0;
        _points = (data['referral_points'] as num?)?.toInt() ?? 0;
        _isLoading = false;
      }),
    );
  }

  Future<void> _applyCode() async {
    final code = _codeCtrl.text.trim();
    if (code.isEmpty) return;
    setState(() {
      _applying = true;
      _applyResult = null;
    });
    final result =
        await ref.read(authRepositoryProvider).applyReferralCode(code);
    if (!mounted) return;
    result.fold(
      (f) => setState(() {
        _applyOk = false;
        _applyResult = f.message.isNotEmpty ? f.message : 'فشل تطبيق الكود';
        _applying = false;
      }),
      (data) {
        setState(() {
          _applyOk = true;
          _applyResult = data['message']?.toString() ?? 'تم تطبيق الكود!';
          _applying = false;
        });
        _codeCtrl.clear();
        _loadCode();
      },
    );
  }

  Future<void> _redeemPoints() async {
    setState(() {
      _redeeming = true;
    });
    final result = await ref.read(authRepositoryProvider).redeemPoints();
    if (!mounted) return;
    result.fold(
      (f) {
        setState(() => _redeeming = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(f.message, style: GoogleFonts.cairo()),
          backgroundColor: AppColors.error500,
          behavior: SnackBarBehavior.floating,
        ));
      },
      (data) {
        setState(() {
          _points = (data['remaining_points'] as num?)?.toInt() ??
              (_points - _kPoints);
          _redeeming = false;
        });
        _showCouponDialog(
          data['coupon_code']?.toString() ?? '',
          (data['discount_amount'] as num?)?.toDouble() ?? 5.0,
          data['expires_at']?.toString() ?? '',
        );
      },
    );
  }

  void _copyCode(String code) {
    Clipboard.setData(ClipboardData(text: code));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('تم نسخ الكود!', style: GoogleFonts.cairo()),
      backgroundColor: AppColors.success500,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 2),
    ));
  }

  void _showCouponDialog(String code, double discount, String expiresAt) {
    final expiry = expiresAt.isNotEmpty
        ? expiresAt.substring(0, 10) // yyyy-mm-dd
        : '';

    showDialog(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
          contentPadding: EdgeInsets.all(24.w),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('🎉', style: TextStyle(fontSize: 42.sp)),
              SizedBox(height: 8.h),
              Text(
                'تم إنشاء كوبون الخصم!',
                style: GoogleFonts.cairo(
                    fontSize: 18.sp, fontWeight: FontWeight.w900),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 4.h),
              Text(
                'خصم $discount دينار على أي متجر',
                style: GoogleFonts.cairo(
                    fontSize: 13.sp, color: AppColors.neutral500),
              ),
              SizedBox(height: 20.h),
              // Code box
              GestureDetector(
                onTap: () => _copyCode(code),
                child: Container(
                  width: double.infinity,
                  padding:
                      EdgeInsets.symmetric(vertical: 14.h, horizontal: 20.w),
                  decoration: BoxDecoration(
                    gradient:
                        const LinearGradient(colors: [_kPurple, _kPurpleD]),
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        code,
                        style: GoogleFonts.robotoMono(
                          color: Colors.white,
                          fontSize: 26.sp,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 4,
                        ),
                      ),
                      SizedBox(width: 12.w),
                      const Icon(Icons.copy_rounded,
                          color: Colors.white70, size: 22),
                    ],
                  ),
                ),
              ),
              if (expiry.isNotEmpty) ...[
                SizedBox(height: 10.h),
                Text(
                  'صالح حتى: $expiry',
                  style: GoogleFonts.cairo(
                      fontSize: 12.sp, color: AppColors.neutral400),
                ),
              ],
              SizedBox(height: 20.h),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kPurple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r)),
                  ),
                  child: Text('تم',
                      style: GoogleFonts.cairo(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.neutral50,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          title: Text(
            'نظام الإحالة',
            style: GoogleFonts.cairo(
              fontSize: 18.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.neutral900,
            ),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new,
                color: AppColors.neutral900),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator(color: _kPurple))
            : _error != null
                ? _buildError()
                : SafeArea(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 100.h),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildHeroCard(),
                          SizedBox(height: 16.h),
                          _buildPointsCard(),
                          SizedBox(height: 16.h),
                          _buildApplyCard(),
                          SizedBox(height: 16.h),
                          _buildHowItWorks(),
                        ],
                      ),
                    ),
                  ),
      ),
    );
  }

  // ── Widgets ────────────────────────────────────────────────────────────────

  Widget _buildHeroCard() {
    return Container(
      padding: EdgeInsets.all(24.w),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_kPurple, _kPurpleD],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: [
          BoxShadow(
            color: _kPurple.withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          const Icon(Icons.card_giftcard_rounded,
              color: Colors.white, size: 48),
          SizedBox(height: 12.h),
          Text(
            'كودك الخاص للإحالة',
            style: GoogleFonts.cairo(fontSize: 14.sp, color: Colors.white70),
          ),
          SizedBox(height: 8.h),
          // Code display
          GestureDetector(
            onTap: () => _copyCode(_myCode ?? ''),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 12.h),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _myCode ?? '—',
                    style: GoogleFonts.robotoMono(
                      fontSize: 28.sp,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: 4,
                    ),
                  ),
                  SizedBox(width: 14.w),
                  const Icon(Icons.copy_rounded,
                      color: Colors.white70, size: 22),
                ],
              ),
            ),
          ),
          SizedBox(height: 16.h),
          // Stats row
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _statChip(Icons.people_alt_rounded, '$_totalReferrals إحالة'),
              SizedBox(width: 10.w),
              _statChip(Icons.star_rounded, '$_points نقطة', color: _kGold),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statChip(IconData icon, String label, {Color color = Colors.white}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(30.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          SizedBox(width: 6.w),
          Text(label,
              style: GoogleFonts.cairo(
                  fontSize: 13.sp,
                  color: Colors.white,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildPointsCard() {
    final progress = (_points % _kPoints) / _kPoints;
    final canRedeem = _points >= _kPoints;
    final progressLabel = canRedeem
        ? 'لديك ما يكفي لاستبدال كوبون! 🎉'
        : '${_points % _kPoints} / $_kPoints نقطة نحو الكوبون التالي';

    return Container(
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(10.w),
                decoration: BoxDecoration(
                  color: _kGold.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: const Icon(Icons.stars_rounded, color: _kGold, size: 22),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'رصيد النقاط',
                      style: GoogleFonts.cairo(
                          fontSize: 16.sp, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      '$_points نقطة',
                      style: GoogleFonts.cairo(
                        fontSize: 13.sp,
                        color: canRedeem ? _kPurple : AppColors.neutral500,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 16.h),
          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8.r),
            child: LinearProgressIndicator(
              value: canRedeem ? 1.0 : progress,
              minHeight: 10.h,
              backgroundColor: AppColors.neutral100,
              valueColor:
                  AlwaysStoppedAnimation<Color>(canRedeem ? _kPurple : _kGold),
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            progressLabel,
            style: GoogleFonts.cairo(
              fontSize: 12.sp,
              color: canRedeem ? _kPurple : AppColors.neutral500,
              fontWeight: canRedeem ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          SizedBox(height: 16.h),
          // Redeem button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: canRedeem && !_redeeming ? _redeemPoints : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: _kPurple,
                disabledBackgroundColor: AppColors.neutral200,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 14.h),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r)),
                elevation: canRedeem ? 2 : 0,
              ),
              icon: _redeeming
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.redeem_rounded),
              label: Text(
                _redeeming
                    ? 'جاري الاستبدال...'
                    : canRedeem
                        ? 'استبدل $_kPoints نقطة بكوبون خصم 5%'
                        : 'تحتاج $_kPoints نقطة للاستبدال',
                style: GoogleFonts.cairo(
                    fontWeight: FontWeight.w700, fontSize: 14.sp),
              ),
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            '* الكوبون بخصم 5% صالح في أي متجر لمدة 30 يوماً',
            style:
                GoogleFonts.cairo(fontSize: 11.sp, color: AppColors.neutral400),
          ),
        ],
      ),
    );
  }

  Widget _buildApplyCard() {
    return Container(
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('هل لديك كود إحالة؟',
              style: GoogleFonts.cairo(
                  fontSize: 16.sp, fontWeight: FontWeight.w700)),
          SizedBox(height: 4.h),
          Text(
            'أدخل كود صديقك — يكسب 50 نقطة ويستبدلها بخصومات.',
            style:
                GoogleFonts.cairo(fontSize: 12.sp, color: AppColors.neutral500),
          ),
          SizedBox(height: 14.h),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _codeCtrl,
                  textCapitalization: TextCapitalization.characters,
                  style: GoogleFonts.robotoMono(
                      fontSize: 16.sp,
                      letterSpacing: 2,
                      fontWeight: FontWeight.w700),
                  decoration: InputDecoration(
                    hintText: 'XXXXXXXX',
                    hintStyle: GoogleFonts.robotoMono(
                        color: AppColors.neutral300, letterSpacing: 2),
                    filled: true,
                    fillColor: AppColors.neutral50,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                      borderSide: const BorderSide(color: AppColors.neutral200),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                      borderSide: const BorderSide(color: AppColors.neutral200),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                      borderSide: const BorderSide(color: _kPurple, width: 1.5),
                    ),
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              ElevatedButton(
                onPressed: _applying ? null : _applyCode,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kPurple,
                  foregroundColor: Colors.white,
                  padding:
                      EdgeInsets.symmetric(horizontal: 18.w, vertical: 14.h),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r)),
                  elevation: 0,
                ),
                child: _applying
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : Text('تطبيق',
                        style: GoogleFonts.cairo(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          if (_applyResult != null) ...[
            SizedBox(height: 10.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
              decoration: BoxDecoration(
                color: (_applyOk ? AppColors.success500 : AppColors.error500)
                    .withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Row(
                children: [
                  Icon(
                    _applyOk ? Icons.check_circle_outline : Icons.error_outline,
                    color: _applyOk ? AppColors.success500 : AppColors.error500,
                    size: 18,
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      _applyResult!,
                      style: GoogleFonts.cairo(
                        fontSize: 12.sp,
                        color: _applyOk
                            ? AppColors.success600
                            : AppColors.error600,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHowItWorks() {
    final steps = [
      (Icons.share_rounded, 'شارك كودك', 'أرسل كودك الخاص لأصدقائك'),
      (Icons.person_add_rounded, 'صديقك يسجّل', 'يدخل كودك ويكسب لك 50 نقطة'),
      (Icons.stars_rounded, 'اجمع النقاط', 'كل إحالة ناجحة = 50 نقطة'),
      (
        Icons.local_offer_rounded,
        'استبدل بكوبون',
        '100 نقطة = كوبون خصم 5% لأي متجر'
      ),
    ];

    return Container(
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('كيف يعمل النظام؟',
              style: GoogleFonts.cairo(
                  fontSize: 16.sp, fontWeight: FontWeight.w700)),
          SizedBox(height: 16.h),
          ...steps.asMap().entries.map((e) {
            final idx = e.key;
            final (icon, title, desc) = e.value;
            return Padding(
              padding:
                  EdgeInsets.only(bottom: idx < steps.length - 1 ? 14.h : 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: _kPurple.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Icon(icon, color: _kPurple, size: 20),
                  ),
                  SizedBox(width: 14.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            style: GoogleFonts.cairo(
                                fontSize: 14.sp, fontWeight: FontWeight.w700)),
                        Text(desc,
                            style: GoogleFonts.cairo(
                                fontSize: 12.sp, color: AppColors.neutral500)),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline,
                size: 56, color: AppColors.error500),
            SizedBox(height: 12.h),
            Text('فشل تحميل بيانات الإحالة',
                style: GoogleFonts.cairo(
                    fontSize: 16.sp, fontWeight: FontWeight.bold)),
            SizedBox(height: 8.h),
            Text(_error ?? '',
                style: GoogleFonts.cairo(
                    fontSize: 12.sp, color: AppColors.neutral500),
                textAlign: TextAlign.center),
            SizedBox(height: 20.h),
            ElevatedButton.icon(
              onPressed: _loadCode,
              icon: const Icon(Icons.refresh),
              label: Text('إعادة المحاولة', style: GoogleFonts.cairo()),
              style: ElevatedButton.styleFrom(backgroundColor: _kPurple),
            ),
          ],
        ),
      ),
    );
  }
}
