import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'presentation/providers/auth_repository_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/haptics.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// 3-step forgot password flow:
///   Step 0: Enter email  → POST /auth/forgot-password
///   Step 1: Enter 6-digit code → POST /auth/verify-code
///   Step 2: Enter new password  → POST /auth/reset-password
///   Step 3: Success view
class ForgotPasswordScreen extends HookConsumerWidget {
  const ForgotPasswordScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final emailController = useTextEditingController();
    final codeController = useTextEditingController();
    final passwordController = useTextEditingController();
    final confirmPasswordController = useTextEditingController();

    final step = useState(0); // 0=email, 1=code, 2=newPassword, 3=success
    final isLoading = useState(false);
    final error = useState<String?>(null);
    final showPassword = useState(false);

    // Entrance animation
    final animController = useAnimationController(
      duration: const Duration(milliseconds: 1000),
    );
    final fadeAnim = useAnimation(
      CurvedAnimation(parent: animController, curve: Curves.easeOut),
    );
    final slideAnim = useAnimation(
      Tween<double>(begin: 30, end: 0).animate(
        CurvedAnimation(parent: animController, curve: Curves.easeOutCubic),
      ),
    );

    useEffect(() {
      animController.forward();
      return null;
    }, []);

    // ── Step 0: Send reset code ──
    Future<void> handleSendCode() async {
      AppHaptics.mediumImpact();
      final email = emailController.text.trim();
      if (email.isEmpty) {
        error.value = "يرجى إدخال البريد الإلكتروني";
        return;
      }
      if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(email)) {
        error.value = "يرجى إدخال بريد إلكتروني صحيح";
        return;
      }

      isLoading.value = true;
      error.value = null;

      final result =
          await ref.read(authRepositoryProvider).forgotPasswordSendCode(email);
      result.fold(
        (f) => error.value = "فشل إرسال رمز التحقق. يرجى المحاولة لاحقاً.",
        (_) {
          step.value = 1;
          animController.forward(from: 0.0);
        },
      );
      isLoading.value = false;
    }

    // ── Step 1: Verify code ──
    Future<void> handleVerifyCode() async {
      AppHaptics.mediumImpact();
      final code = codeController.text.trim();
      if (code.isEmpty || code.length != 6) {
        error.value = "يرجى إدخال الرمز المكون من 6 أرقام";
        return;
      }

      isLoading.value = true;
      error.value = null;

      final result = await ref.read(authRepositoryProvider).verifyResetCode(
            emailController.text.trim(),
            code,
          );
      result.fold(
        (f) => error.value = "الرمز غير صحيح أو منتهي الصلاحية",
        (_) {
          step.value = 2;
          animController.forward(from: 0.0);
        },
      );
      isLoading.value = false;
    }

    // ── Step 2: Reset password ──
    Future<void> handleResetPassword() async {
      AppHaptics.mediumImpact();
      final password = passwordController.text.trim();
      final confirmPassword = confirmPasswordController.text.trim();

      if (password.isEmpty) {
        error.value = "يرجى إدخال كلمة المرور الجديدة";
        return;
      }
      if (password.length < 6) {
        error.value = "كلمة المرور يجب أن تكون 6 أحرف على الأقل";
        return;
      }
      if (password != confirmPassword) {
        error.value = "كلمات المرور غير متطابقة";
        return;
      }

      isLoading.value = true;
      error.value = null;

      final result =
          await ref.read(authRepositoryProvider).resetPasswordWithCode(
                emailController.text.trim(),
                codeController.text.trim(),
                password,
              );
      result.fold(
        (f) => error.value = "فشل تحديث كلمة المرور. يرجى المحاولة لاحقاً.",
        (_) {
          step.value = 3;
          animController.forward(from: 0.0);
        },
      );
      isLoading.value = false;
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.neutral900),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: 24.w),
          child: Opacity(
            opacity: fadeAnim,
            child: Transform.translate(
              offset: Offset(0, slideAnim),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ═══ Logo ═══
                  Center(
                    child: Hero(
                      tag: 'app_logo',
                      child: Image.asset(
                        'assets/images/Stacked_logo.png',
                        height: 90,
                      ),
                    ),
                  ),
                  SizedBox(height: 40.h),

                  // ═══ Typography ═══
                  Text(
                    "إعادة تعيين كلمة المرور",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.cairo(
                      fontSize: 26.sp,
                      fontWeight: FontWeight.w800,
                      color: AppColors.neutral900,
                      letterSpacing: -0.5,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    _stepSubtitle(step.value),
                    textAlign: TextAlign.center,
                    style: GoogleFonts.cairo(
                      fontSize: 14.sp,
                      color: AppColors.neutral500,
                    ),
                  ),
                  SizedBox(height: 32.h),

                  // ═══ Step Indicator ═══
                  _StepIndicator(currentStep: step.value),
                  SizedBox(height: 40.h),

                  // ═══ Error Banner ═══
                  if (error.value != null)
                    Padding(
                      padding: EdgeInsets.only(bottom: 24.h),
                      child: Container(
                        padding: EdgeInsets.all(12.w),
                        decoration: BoxDecoration(
                          color: AppColors.error50,
                          borderRadius: BorderRadius.circular(16.r),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline,
                                color: AppColors.error500, size: 20),
                            SizedBox(width: 8.w),
                            Expanded(
                              child: Text(
                                error.value!,
                                style: GoogleFonts.cairo(
                                  fontSize: 13.sp,
                                  color: AppColors.error500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // ═══ Step Logic ═══
                  if (step.value == 0) ...[
                    _PremiumInput(
                      controller: emailController,
                      hint: "البريد الإلكتروني",
                      icon: HeroIcons.envelope,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    SizedBox(height: 32.h),
                    _PrimaryPillButton(
                      label: "إرسال رمز التحقق",
                      isLoading: isLoading.value,
                      onPressed: handleSendCode,
                    ),
                  ] else if (step.value == 1) ...[
                    Text(
                      "تم إرسال رمز مكون من 6 أرقام إلى",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cairo(
                        fontSize: 14.sp,
                        color: AppColors.neutral500,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      emailController.text.trim(),
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cairo(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryColor,
                      ),
                    ),
                    SizedBox(height: 32.h),
                    _PremiumInput(
                      controller: codeController,
                      hint: "000000",
                      icon: HeroIcons.key,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(6),
                      ],
                      textAlign: TextAlign.center,
                      letterSpacing: 12,
                    ),
                    SizedBox(height: 32.h),
                    _PrimaryPillButton(
                      label: "تحقق من الرمز",
                      isLoading: isLoading.value,
                      onPressed: handleVerifyCode,
                    ),
                    SizedBox(height: 16.h),
                    TextButton(
                      onPressed: isLoading.value
                          ? null
                          : () {
                              AppHaptics.lightImpact();
                              error.value = null;
                              step.value = 0;
                            },
                      child: Text(
                        "إعادة إرسال الرمز",
                        style: GoogleFonts.cairo(
                          fontSize: 14.sp,
                          color: AppColors.primaryColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ] else if (step.value == 2) ...[
                    _PremiumInput(
                      controller: passwordController,
                      hint: "كلمة المرور الجديدة",
                      icon: HeroIcons.lockClosed,
                      obscureText: !showPassword.value,
                      suffixIcon: IconButton(
                        icon: Icon(
                          showPassword.value
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: AppColors.neutral400,
                          size: 20,
                        ),
                        onPressed: () {
                          AppHaptics.selectionClick();
                          showPassword.value = !showPassword.value;
                        },
                      ),
                    ),
                    SizedBox(height: 16.h),
                    _PremiumInput(
                      controller: confirmPasswordController,
                      hint: "تأكيد كلمة المرور",
                      icon: HeroIcons.lockClosed,
                      obscureText: !showPassword.value,
                    ),
                    SizedBox(height: 32.h),
                    _PrimaryPillButton(
                      label: "تحديث كلمة المرور",
                      isLoading: isLoading.value,
                      onPressed: handleResetPassword,
                    ),
                  ] else ...[
                    // ── Step 3: Success ──
                    SizedBox(height: 12.h),
                    Container(
                      padding: EdgeInsets.all(24.w),
                      decoration: const BoxDecoration(
                        color: AppColors.success50,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check_circle_outline,
                          color: AppColors.success500, size: 72),
                    ),
                    SizedBox(height: 24.h),
                    Text(
                      "تم بنجاح! ✅",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cairo(
                        fontSize: 26.sp,
                        fontWeight: FontWeight.w800,
                        color: AppColors.neutral900,
                        letterSpacing: -0.5,
                      ),
                    ),
                    SizedBox(height: 12.h),
                    Text(
                      "تم تحديث كلمة المرور بنجاح.\nيمكنك الآن إغلاق هذه الصفحة وتسجيل الدخول بكلمة المرور الجديدة.",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cairo(
                        fontSize: 15.sp,
                        color: AppColors.neutral500,
                      ),
                    ),
                    SizedBox(height: 40.h),
                    _PrimaryPillButton(
                      label: "العودة لتسجيل الدخول",
                      isLoading: false,
                      onPressed: () {
                        AppHaptics.lightImpact();
                        context.go('/login');
                      },
                    ),
                  ],
                  SizedBox(height: 48.h),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String _stepSubtitle(int step) {
    switch (step) {
      case 0:
        return "أدخل بريدك الإلكتروني لتلقي الرمز";
      case 1:
        return "أدخل رمز التحقق الذي وصلك";
      case 2:
        return "اختر كلمة مرور جديدة لحسابك";
      default:
        return "عملية مكتملة";
    }
  }
}

// ═══════════════════════════════════════════════════════════════
// Reusable components (private to this file to match login screen)
// ═══════════════════════════════════════════════════════════════

class _StepIndicator extends StatelessWidget {
  final int currentStep;
  const _StepIndicator({required this.currentStep});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (i) {
        final isActive = i <= currentStep;
        final isCurrent = i == currentStep;
        return Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: isCurrent ? 32 : 10,
              height: 10,
              decoration: BoxDecoration(
                color: isActive
                    ? AppColors.primaryColor
                    : AppColors.neutral200,
                borderRadius: BorderRadius.circular(5.r),
              ),
            ),
            if (i < 2) SizedBox(width: 8.w),
          ],
        );
      }),
    );
  }
}

/// Ultra-Minimalist Flat Input Field (same as LoginScreen)
class _PremiumInput extends StatefulWidget {
  final TextEditingController controller;
  final String hint;
  final HeroIcons icon;
  final bool obscureText;
  final Widget? suffixIcon;
  final TextInputType? keyboardType;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;
  final TextAlign textAlign;
  final double? letterSpacing;

  const _PremiumInput({
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscureText = false,
    this.suffixIcon,
    this.keyboardType,
    this.maxLength,
    this.inputFormatters,
    this.textAlign = TextAlign.right,
    this.letterSpacing,
  });

  @override
  State<_PremiumInput> createState() => _PremiumInputState();
}

class _PremiumInputState extends State<_PremiumInput> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 60.h,
      decoration: BoxDecoration(
        color: _focused ? AppColors.primaryColor.withValues(alpha: 0.05) : AppColors.neutral50,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: _focused ? AppColors.primaryColor : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          if (widget.suffixIcon != null) widget.suffixIcon!,
          Expanded(
            child: Focus(
              onFocusChange: (f) => setState(() => _focused = f),
              child: TextField(
                controller: widget.controller,
                obscureText: widget.obscureText,
                keyboardType: widget.keyboardType,
                textAlign: widget.textAlign,
                maxLength: widget.maxLength,
                inputFormatters: widget.inputFormatters,
                style: GoogleFonts.cairo(
                  fontSize: 15.sp,
                  color: AppColors.neutral900,
                  fontWeight: FontWeight.w600,
                  letterSpacing: widget.letterSpacing,
                ),
                cursorColor: AppColors.primaryColor,
                decoration: InputDecoration(
                  hintText: widget.hint,
                  counterText: '',
                  hintStyle: GoogleFonts.cairo(
                    color: AppColors.neutral400,
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w500,
                  ),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 16.w),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.only(right: 16.w, left: 12.w),
            child: HeroIcon(
              widget.icon,
              size: 22,
              color: _focused ? AppColors.primaryColor : AppColors.neutral400,
              style: _focused ? HeroIconStyle.solid : HeroIconStyle.outline,
            ),
          ),
        ],
      ),
    );
  }
}

/// Pill Shaped Solid Button (same as LoginScreen logic)
class _PrimaryPillButton extends StatelessWidget {
  final String label;
  final bool isLoading;
  final VoidCallback onPressed;

  const _PrimaryPillButton({
    required this.label,
    required this.isLoading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56.h,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(100.r), // Pill shape
          ),
        ),
        child: isLoading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
              )
            : Text(
                label,
                style: GoogleFonts.cairo(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
      ),
    );
  }
}
