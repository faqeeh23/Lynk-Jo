import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/haptics.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class LoginScreen extends HookConsumerWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final emailController = useTextEditingController();
    final passwordController = useTextEditingController();
    final showPassword = useState(false);
    final authState = ref.watch(authProvider);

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

    final isAppleSupported = useState(false);

    useEffect(() {
      // Sign in with Apple is not offered on Android (native flow is iOS/macOS).
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        isAppleSupported.value = false;
      } else {
        SignInWithApple.isAvailable().then((available) {
          if (context.mounted) {
            isAppleSupported.value = available;
          }
        });
      }
      animController.forward();
      return null;
    }, []);

    useEffect(() {
      if (authState.isAuthenticated) {
        Future.microtask(() {
          if (context.mounted) context.go('/');
        });
      }
      return null;
    }, [authState.isAuthenticated]);

    return Scaffold(
      backgroundColor: Colors.white,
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
                  SizedBox(height: 48.h),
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

                  // ═══ Header Typography ═══
                  Text(
                    "أهلاً بك من جديد",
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
                    "سجل دخولك للمتابعة",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.cairo(
                      fontSize: 14.sp,
                      color: AppColors.neutral500,
                    ),
                  ),
                  SizedBox(height: 40.h),

                  // ═══ Email ═══
                  _PremiumInput(
                    controller: emailController,
                    hint: "البريد الإلكتروني",
                    icon: HeroIcons.envelope,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  SizedBox(height: 16.h),

                  // ═══ Password ═══
                  _PremiumInput(
                    controller: passwordController,
                    hint: "كلمة المرور",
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

                  // ═══ Forgot Password ═══
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: 8.h, horizontal: 4.w),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () => context.push('/forgot-password'),
                      child: Text(
                        "نسيت كلمة المرور؟",
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 13.sp,
                          color: AppColors.neutral500,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 32.h),

                  // ═══ Error ═══
                  if (authState.error != null)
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
                                authState.error!,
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

                  // ═══ Login Button (Pill Shaped Solid) ═══
                  SizedBox(
                    height: 56.h,
                    child: ElevatedButton(
                      onPressed: authState.isLoading
                          ? null
                          : () {
                              final email = emailController.text.trim();
                              final password = passwordController.text;
                              if (email.isEmpty || password.isEmpty) {
                                ref.read(authProvider.notifier).setError('يرجى إدخال البريد الإلكتروني وكلمة المرور');
                                return;
                              }
                              if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(email)) {
                                ref.read(authProvider.notifier).setError('يرجى إدخال بريد إلكتروني صحيح');
                                return;
                              }
                              if (password.length < 6) {
                                ref.read(authProvider.notifier).setError('كلمة المرور يجب أن تكون 6 أحرف على الأقل');
                                return;
                              }
                              AppHaptics.mediumImpact();
                              ref.read(authProvider.notifier).login(email, password);
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryColor,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(100.r), // Pill shape
                        ),
                      ),
                      child: authState.isLoading
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                            )
                          : Text(
                              "تسجيل الدخول",
                              style: GoogleFonts.cairo(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                    ),
                  ),
                  SizedBox(height: 40.h),

                  // ═══ Divider ═══
                  Row(
                    children: [
                      Expanded(child: Divider(color: AppColors.neutral100, thickness: 1.5)),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16.w),
                        child: Text(
                          "أو الدخول عبر",
                          style: GoogleFonts.cairo(
                            color: AppColors.neutral400,
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Expanded(child: Divider(color: AppColors.neutral100, thickness: 1.5)),
                    ],
                  ),
                  SizedBox(height: 24.h),

                  // ═══ Google & Apple Sign In ═══
                  Column(
                    children: [
                      _CircleSocialButton(
                        icon: 'G',
                        onTap: () {
                          AppHaptics.lightImpact();
                          ref.read(authProvider.notifier).signInWithGoogle();
                        },
                        isLoading: authState.isLoading,
                      ),
                      if (isAppleSupported.value) ...[
                        SizedBox(height: 16.h),
                        SizedBox(
                          width: double.infinity,
                          height: 56.h,
                          child: SignInWithAppleButton(
                            onPressed: authState.isLoading ? () {} : () {
                              AppHaptics.lightImpact();
                              ref.read(authProvider.notifier).signInWithApple();
                            },
                            text: "الدخول باستخدام Apple",
                            style: SignInWithAppleButtonStyle.black,
                            borderRadius: BorderRadius.circular(100.r), // pill shape to match other buttons
                          ),
                        ),
                      ],
                    ],
                  ),
                  SizedBox(height: 48.h),

                  // ═══ Footer ═══
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "ليس لديك حساب؟",
                        style: GoogleFonts.cairo(
                          fontSize: 14.sp,
                          color: AppColors.neutral500,
                        ),
                      ),
                      SizedBox(width: 8.w),
                      GestureDetector(
                        onTap: () => context.push('/signup'),
                        child: Text(
                          "إنشاء حساب جديد",
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.bold,
                            fontSize: 14.sp,
                            color: AppColors.primaryColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 16.h),
                  TextButton(
                    onPressed: () => context.go('/'),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.arrow_back, size: 16, color: AppColors.neutral400),
                        SizedBox(width: 6.w),
                        Text(
                          "المتابعة كزائر",
                          style: GoogleFonts.cairo(
                            fontSize: 14.sp,
                            color: AppColors.neutral500,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 32.h),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════

/// Minimalist Circular Google Button
class _CircleSocialButton extends StatelessWidget {
  final String icon;
  final VoidCallback onTap;
  final bool isLoading;

  const _CircleSocialButton({
    required this.icon,
    required this.onTap,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: isLoading ? null : onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 60.w,
          height: 60.w,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.neutral200, width: 1.5),
          ),
          child: Center(
            child: isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryColor),
                  )
                : Text(
                    icon,
                    style: GoogleFonts.poppins(
                      fontSize: 22.sp,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryColor,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

/// Ultra-Minimalist Flat Input Field
class _PremiumInput extends StatefulWidget {
  final TextEditingController controller;
  final String hint;
  final HeroIcons icon;
  final bool obscureText;
  final Widget? suffixIcon;
  final TextInputType? keyboardType;

  const _PremiumInput({
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscureText = false,
    this.suffixIcon,
    this.keyboardType,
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
                textAlign: TextAlign.right,
                style: GoogleFonts.cairo(
                  fontSize: 15.sp,
                  color: AppColors.neutral900,
                  fontWeight: FontWeight.w600,
                ),
                cursorColor: AppColors.primaryColor,
                decoration: InputDecoration(
                  hintText: widget.hint,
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
