import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import '../../core/providers/auth_provider.dart';
import 'presentation/providers/auth_repository_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/haptics.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class SignupScreen extends HookConsumerWidget {
  const SignupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nameController = useTextEditingController();
    final emailController = useTextEditingController();
    final cityController = useTextEditingController();
    final passwordController = useTextEditingController();
    final confirmPasswordController = useTextEditingController();
    final showPassword = useState(false);
    final strength = useState(0);
    final authState = ref.watch(authProvider);

    final jordanCities = [
      "عمان",
      "إربد",
      "الزرقاء",
      "العقبة",
      "المفرق",
      "جرش",
      "عجلون",
      "مادبا",
      "الكرك",
      "الطفيلة",
      "معان",
      "السلط"
    ];

    void calculateStrength(String pass) {
      if (pass.isEmpty) {
        strength.value = 0;
      } else if (pass.length < 6) {
        strength.value = 1;
      } else if (pass.length >= 8 && RegExp(r'[0-9]').hasMatch(pass)) {
        strength.value = 3;
      } else {
        strength.value = 2;
      }
    }

    // Animation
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
                  SizedBox(height: 24.h),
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
                  SizedBox(height: 16.h),

                  // ═══ Header Typography ═══
                  Text(
                    "إنشاء حساب جديد",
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
                    "انضم لعائلتنا واستمتع بتجربة تسوق فريدة",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.cairo(
                      fontSize: 14.sp,
                      color: AppColors.neutral500,
                    ),
                  ),
                  SizedBox(height: 32.h),

                  // ═══ Name ═══
                  _PremiumInput(
                    controller: nameController,
                    hint: "الاسم الكامل",
                    icon: HeroIcons.user,
                  ),
                  SizedBox(height: 14.h),

                  // ═══ Email ═══
                  _PremiumInput(
                    controller: emailController,
                    hint: "البريد الإلكتروني",
                    icon: HeroIcons.envelope,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  SizedBox(height: 14.h),

                  // ═══ City ═══
                  _PremiumInput(
                    controller: cityController,
                    hint: "المدينة",
                    icon: HeroIcons.mapPin,
                    readOnly: true,
                    onTap: () {
                      AppHaptics.lightImpact();
                      showModalBottomSheet(
                        context: context,
                        backgroundColor: Colors.transparent,
                        builder: (context) => _CityPicker(
                          cities: jordanCities,
                          onSelect: (city) {
                            cityController.text = city;
                            Navigator.pop(context);
                          },
                        ),
                      );
                    },
                    suffixIcon: const Icon(Icons.keyboard_arrow_down,
                        color: AppColors.neutral400),
                  ),
                  SizedBox(height: 14.h),

                  // ═══ Password ═══
                  _PremiumInput(
                    controller: passwordController,
                    hint: "كلمة المرور",
                    icon: HeroIcons.lockClosed,
                    obscureText: !showPassword.value,
                    onChanged: calculateStrength,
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

                  if (passwordController.text.isNotEmpty) ...[
                    SizedBox(height: 12.h),
                    _PasswordStrengthBar(strength: strength.value),
                  ],
                  SizedBox(height: 14.h),

                  // ═══ Confirm Password ═══
                  _PremiumInput(
                    controller: confirmPasswordController,
                    hint: "تأكيد كلمة المرور",
                    icon: HeroIcons.lockClosed,
                    obscureText: !showPassword.value,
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

                  // ═══ Register Button (Pill Shaped Solid) ═══
                  SizedBox(
                    height: 56.h,
                    child: ElevatedButton(
                      onPressed: authState.isLoading
                          ? null
                          : () async {
                              AppHaptics.mediumImpact();
                              if (nameController.text.trim().isEmpty ||
                                  emailController.text.trim().isEmpty ||
                                  passwordController.text.isEmpty ||
                                  cityController.text.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('يرجى تعبئة جميع الحقول', style: GoogleFonts.cairo()),
                                    backgroundColor: AppColors.error500,
                                  ),
                                );
                                return;
                              }
                              if (passwordController.text != confirmPasswordController.text) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('كلمات المرور غير متطابقة', style: GoogleFonts.cairo()),
                                    backgroundColor: AppColors.error500,
                                  ),
                                );
                                return;
                              }
                              if (passwordController.text.length < 6) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('كلمة المرور يجب أن تكون 6 أحرف على الأقل', style: GoogleFonts.cairo()),
                                    backgroundColor: AppColors.error500,
                                  ),
                                );
                                return;
                              }

                              // Send verification code
                              final sendResult = await ref
                                  .read(authRepositoryProvider)
                                  .sendVerificationCode(
                                      emailController.text.trim());
                              if (sendResult.isLeft()) {
                                if (context.mounted) {
                                  final msg = sendResult.fold(
                                    (f) => f.message.contains('already')
                                        ? 'البريد الإلكتروني مسجل مسبقاً'
                                        : 'فشل إرسال رمز التحقق',
                                    (_) => '',
                                  );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content:
                                          Text(msg, style: GoogleFonts.cairo()),
                                      backgroundColor: AppColors.error500,
                                    ),
                                  );
                                }
                                return;
                              }

                              if (context.mounted) {
                                final verified = await _showVerificationDialog(
                                    context, ref, emailController.text.trim());
                                if (verified == true && context.mounted) {
                                  ref.read(authProvider.notifier).signup(
                                        nameController.text,
                                        emailController.text,
                                        passwordController.text,
                                      );
                                }
                              }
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
                              "إنشاء الحساب",
                              style: GoogleFonts.cairo(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                    ),
                  ),
                  SizedBox(height: 32.h),

                  // ═══ Divider ═══
                  Row(
                    children: [
                      Expanded(child: Divider(color: AppColors.neutral100, thickness: 1.5)),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16.w),
                        child: Text(
                          "أو التسجيل عبر",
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
                            text: "التسجيل باستخدام Apple",
                            style: SignInWithAppleButtonStyle.black,
                            borderRadius: BorderRadius.circular(100.r), // pill shape to match other buttons
                          ),
                        ),
                      ],
                    ],
                  ),
                  SizedBox(height: 24.h),

                  // ═══ Footer ═══
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "لديك حساب بالفعل؟",
                        style: GoogleFonts.cairo(
                          fontSize: 14.sp,
                          color: AppColors.neutral500,
                        ),
                      ),
                      SizedBox(width: 8.w),
                      GestureDetector(
                        onTap: () => context.pop(),
                        child: Text(
                          "تسجيل الدخول",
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
// VERIFICATION DIALOG
// ═══════════════════════════════════════════════════════════════════

Future<bool?> _showVerificationDialog(
    BuildContext context, WidgetRef ref, String email) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    isDismissible: false,
    builder: (ctx) => _VerificationSheet(email: email),
  );
}

class _VerificationSheet extends ConsumerStatefulWidget {
  final String email;
  const _VerificationSheet({required this.email});

  @override
  ConsumerState<_VerificationSheet> createState() => _VerificationSheetState();
}

class _VerificationSheetState extends ConsumerState<_VerificationSheet> {
  final _codeController = TextEditingController();
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final code = _codeController.text.trim();
    if (code.length != 6) {
      setState(() => _error = "يرجى إدخال الرمز المكون من 6 أرقام");
      return;
    }
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final result = await ref
        .read(authRepositoryProvider)
        .verifyEmailCode(widget.email, code);
    if (!mounted) return;
    result.fold(
      (f) => setState(() {
        _isLoading = false;
        _error = "الرمز غير صحيح أو منتهي الصلاحية";
      }),
      (_) => Navigator.of(context).pop(true),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 24.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.neutral300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            SizedBox(height: 24.h),

            // Icon
            Container(
              padding: EdgeInsets.all(16.w),
              decoration: const BoxDecoration(
                color: AppColors.primary50,
                shape: BoxShape.circle,
              ),
              child: const HeroIcon(HeroIcons.envelope,
                  size: 32,
                  color: AppColors.primaryColor,
                  style: HeroIconStyle.solid),
            ),
            SizedBox(height: 16.h),

            Text("تأكيد البريد الإلكتروني",
                style: GoogleFonts.cairo(
                    fontSize: 20.sp,
                    fontWeight: FontWeight.bold,
                    color: AppColors.neutral900)),
            SizedBox(height: 8.h),
            Text("تم إرسال رمز مكون من 6 أرقام إلى",
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(
                    fontSize: 14.sp, color: AppColors.neutral500)),
            SizedBox(height: 4.h),
            Text(widget.email,
                style: GoogleFonts.cairo(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryColor)),
            SizedBox(height: 24.h),

            // Code input
            Container(
              height: 60,
              decoration: BoxDecoration(
                color: AppColors.neutral50,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(color: AppColors.neutral200, width: 1.5),
              ),
              child: TextField(
                controller: _codeController,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                maxLength: 6,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                style: GoogleFonts.cairo(
                  fontSize: 28.sp,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 14,
                  color: AppColors.primaryColor,
                ),
                cursorColor: AppColors.primaryColor,
                decoration: InputDecoration(
                  hintText: "000000",
                  counterText: '',
                  hintStyle: GoogleFonts.cairo(
                      color: AppColors.neutral300,
                      fontSize: 28.sp,
                      letterSpacing: 14),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 16.w),
                ),
              ),
            ),

            if (_error != null) ...[
              SizedBox(height: 12.h),
              Text(_error!,
                  style: GoogleFonts.cairo(
                      fontSize: 13.sp, color: AppColors.error500)),
            ],

            SizedBox(height: 20.h),

            // Verify button
            Container(
              width: double.infinity,
              height: 52,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF202644),
                    Color(0xFF2d3558),
                    Color(0xFF3a4570)
                  ],
                ),
                borderRadius: BorderRadius.circular(16.r),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryColor.withValues(alpha: 0.25),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: _isLoading ? null : _verify,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  shadowColor: Colors.transparent,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16.r)),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2.5))
                    : Text("تحقق من الرمز",
                        style: GoogleFonts.cairo(
                            fontSize: 16.sp, fontWeight: FontWeight.bold)),
              ),
            ),
            SizedBox(height: 12.h),

            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text("إلغاء",
                  style: GoogleFonts.cairo(
                      fontSize: 14.sp, color: AppColors.neutral500)),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// REUSABLE COMPONENTS
// ═══════════════════════════════════════════════════════════════════

class _PasswordStrengthBar extends StatelessWidget {
  final int strength;
  const _PasswordStrengthBar({required this.strength});

  @override
  Widget build(BuildContext context) {
    final colors = [
      AppColors.neutral200,
      AppColors.error500,
      AppColors.warning500,
      AppColors.success500
    ];
    final labels = ['', 'ضعيفة', 'متوسطة', 'قوية'];
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 5,
            decoration: BoxDecoration(
              color: AppColors.neutral100,
              borderRadius: BorderRadius.circular(3.r),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerRight,
              widthFactor: strength / 3,
              child: Container(
                decoration: BoxDecoration(
                  color: colors[strength],
                  borderRadius: BorderRadius.circular(3.r),
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: 8.w),
        Text(labels[strength],
            style: GoogleFonts.cairo(
                fontSize: 12.sp,
                color: colors[strength],
                fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _CityPicker extends StatelessWidget {
  final List<String> cities;
  final Function(String) onSelect;
  const _CityPicker({required this.cities, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(height: 12.h),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.neutral300,
              borderRadius: BorderRadius.circular(2.r),
            ),
          ),
          SizedBox(height: 16.h),
          Text("اختر المدينة",
              style: GoogleFonts.cairo(
                  fontSize: 18.sp, fontWeight: FontWeight.bold)),
          SizedBox(height: 8.h),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: cities.length,
              itemBuilder: (context, index) {
                return ListTile(
                  title: Text(cities[index],
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cairo(fontSize: 16.sp)),
                  onTap: () {
                    AppHaptics.lightImpact();
                    onSelect(cities[index]);
                  },
                );
              },
            ),
          ),
          SizedBox(height: 24.h),
        ],
      ),
    );
  }
}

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
  final bool readOnly;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;

  const _PremiumInput({
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscureText = false,
    this.suffixIcon,
    this.keyboardType,
    this.readOnly = false,
    this.onTap,
    this.onChanged,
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
                readOnly: widget.readOnly,
                onTap: widget.onTap,
                onChanged: widget.onChanged,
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
