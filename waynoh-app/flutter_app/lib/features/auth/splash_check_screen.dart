import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers/auth_provider.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Splash screen that checks authentication status on app startup
/// Prevents the "flash" where login screen appears briefly before redirecting
class SplashCheckScreen extends ConsumerStatefulWidget {
  const SplashCheckScreen({super.key});

  @override
  ConsumerState<SplashCheckScreen> createState() => _SplashCheckScreenState();
}

class _SplashCheckScreenState extends ConsumerState<SplashCheckScreen> {
  @override
  Widget build(BuildContext context) {
    // Listen for state changes and navigate accordingly
    ref.listen<AuthState>(authProvider, (previous, next) {
      if (!mounted) return;

      if (next.status == AuthStatus.authenticated) {
        // User is logged in - go to home
        context.go('/');
      } else if (next.status == AuthStatus.unauthenticated) {
        // User is not logged in - go to login
        context.go('/login');
      } else if (next.status == AuthStatus.error) {
        // Handle error if needed, or go to login
        context.go('/login');
      }
      // If authenticating/initial, stay on splash screen
    });

    // Check current state immediately in case it's already settled
    final authState = ref.watch(authProvider);
    if (authState.status == AuthStatus.authenticated) {
      // Use microtask to avoid build-phase navigation
      Future.microtask(() {
        // ignore: use_build_context_synchronously
        if (mounted) context.go('/');
      });
    } else if (authState.status == AuthStatus.unauthenticated) {
      Future.microtask(() {
        // ignore: use_build_context_synchronously
        if (mounted) context.go('/login');
      });
    }

    // Show loading indicator while checking
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Your app logo here
              // Image.asset('assets/images/logo.png', width: 120),
              const Icon(
                Icons.shopping_bag,
                size: 80,
                color: Color(0xFF6366F1),
              ),
              SizedBox(height: 24.h),
              const CircularProgressIndicator(),
              SizedBox(height: 16.h),
              Text(
                'جاري التحميل...',
                style: TextStyle(
                  fontSize: 16.sp,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
