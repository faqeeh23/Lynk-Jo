import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/providers/auth_provider.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeIn,
    );

    _fadeController.forward();
    _navigateToNextScreen();
  }

  Future<void> _navigateToNextScreen() async {
    await Future.delayed(const Duration(milliseconds: 3000));
    if (!mounted) return;

    // --- Continue Normal Routing ---
    // Check if onboarding was completed
    final prefs = await SharedPreferences.getInstance();
    final onboardingCompleted = prefs.getBool('onboarding_completed') ?? false;

    if (!onboardingCompleted) {
      if (!mounted) return;
      context.go('/onboarding');
      return;
    }

    final isLoggedIn = ref.read(isLoggedInProvider);
    if (!mounted) return;
    if (isLoggedIn) {
      context.go('/');
    } else {
      context.go('/login');
    }
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0F172A), // Deep Dark Navy
              Color(0xFF38BDF8), // Bright Sky Blue
            ],
          ),
        ),
        child: Stack(
          children: [
            Center(
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Logo & Text Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // SVG Logo
                        // Custom SVG Logo
                        SvgPicture.asset(
                          'assets/images/logo_withnoBackground.svg',
                          height: 200,
                          width: 400,
                          placeholderBuilder: (context) => const SizedBox(
                            height: 200,
                            child: Center(
                              child: CircularProgressIndicator(
                                  color: Colors.white24),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 10.h),
                    // Arabic Subtitle
                    Text(
                      'نوّرتنا في تطبيقك',
                      style: GoogleFonts.cairo(
                        fontSize: 16.sp,
                        color: Colors.white.withAlpha(230),
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Audio Wave Loading Indicator at Bottom
            Positioned(
              bottom: 50.h,
              left: 0.w,
              right: 0.w,
              child: Center(
                child: _AudioWaveLoader(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AudioWaveLoader extends StatefulWidget {
  @override
  State<_AudioWaveLoader> createState() => _AudioWaveLoaderState();
}

class _AudioWaveLoaderState extends State<_AudioWaveLoader>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 20,
      width: 40,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(4, (index) {
          return _AnimatedBar(
            controller: _controller,
            delay: index * 0.2,
          );
        }),
      ),
    );
  }
}

class _AnimatedBar extends StatelessWidget {
  final AnimationController controller;
  final double delay;

  const _AnimatedBar({required this.controller, required this.delay});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final double t = (controller.value + delay) % 1.0;
        final double height = 10 + (10 * (0.5 - (t - 0.5).abs()) * 2);
        return Container(
          width: 4,
          height: height,
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(204),
            borderRadius: BorderRadius.circular(2.r),
          ),
        );
      },
    );
  }
}
