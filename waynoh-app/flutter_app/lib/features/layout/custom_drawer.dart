import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart' as hi;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/cart_provider.dart';
import '../../../core/providers/favorites_provider.dart';
import '../../../core/providers/orders_provider.dart';

class CustomDrawer extends ConsumerWidget {
  const CustomDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final cartCount = ref.watch(cartProvider).totalItemCount;
    final isStore = user?['role'] == 'store' || user?['position'] == 'store';
    final isAdmin = user?['admin'] == true || user?['role'] == 'admin';

    return Drawer(
      width: MediaQuery.of(context).size.width * 0.86,
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Stack(
        children: [
          // Background white base
          Positioned.fill(
            child: Container(color: AppColors.backgroundColor),
          ),

          // Decorative top orb
          Positioned(
            top: -60,
            right: -60,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.primaryColor.withValues(alpha: 0.18),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          // Content
          SafeArea(
            child: Column(
              children: [
                // ── Header ──────────────────────────────────────────────
                _DrawerHeader(user: user, isStore: isStore),

                // ── Menu ────────────────────────────────────────────────
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding:
                        EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Store/Admin Panel Cards
                        if (isStore || isAdmin) ...[
                          _RoleBanner(isStore: isStore, isAdmin: isAdmin),
                          SizedBox(height: 14.h),
                        ],

                        const _SectionLabel('تصفح'),
                        _DrawerTile(
                          icon: hi.HeroIcons.home,
                          label: 'الرئيسية',
                          iconColor: AppColors.primaryColor,
                          isActive:
                              GoRouterState.of(context).uri.toString() == '/',
                          onTap: () {
                            context.pop();
                            context.go('/');
                          },
                        ),
                        _DrawerTile(
                          icon: hi.HeroIcons.buildingStorefront,
                          label: 'المتاجر',
                          iconColor: const Color(0xFF0891B2),
                          onTap: () {
                            context.pop();
                            context.go('/stores');
                          },
                        ),
                        _DrawerTile(
                          icon: hi.HeroIcons.magnifyingGlass,
                          label: 'البحث',
                          iconColor: const Color(0xFF7C3AED),
                          onTap: () {
                            context.pop();
                            context.push('/search');
                          },
                        ),

                        SizedBox(height: 6.h),
                        const _SectionLabel('حسابي'),
                        _DrawerTile(
                          icon: hi.HeroIcons.userCircle,
                          label: 'الملف الشخصي',
                          iconColor: AppColors.primaryLight,
                          onTap: () {
                            context.pop();
                            context.go('/profile');
                          },
                        ),
                        _DrawerTile(
                          icon: hi.HeroIcons.shoppingBag,
                          label: 'طلباتي',
                          iconColor: const Color(0xFF059669),
                          onTap: () {
                            context.pop();
                            context.go('/orders');
                          },
                        ),
                        _DrawerTile(
                          icon: hi.HeroIcons.heart,
                          label: 'المفضلة',
                          iconColor: const Color(0xFFE91E63),
                          onTap: () {
                            context.pop();
                            context.go('/favorites');
                          },
                        ),
                        _DrawerTile(
                          icon: hi.HeroIcons.shoppingCart,
                          label: 'سلة التسوق',
                          iconColor: AppColors.accentDark,
                          badge: cartCount > 0 ? '$cartCount' : null,
                          onTap: () {
                            context.pop();
                            context.push('/cart');
                          },
                        ),
                        _DrawerTile(
                          icon: hi.HeroIcons.mapPin,
                          label: 'عناويني',
                          iconColor: const Color(0xFFF97316),
                          onTap: () {
                            context.pop();
                            context.go('/saved-addresses');
                          },
                        ),
                        _DrawerTile(
                          icon: hi.HeroIcons.chatBubbleLeftRight,
                          label: 'الرسائل',
                          iconColor: const Color(0xFF0EA5E9),
                          onTap: () {
                            context.pop();
                            context.go('/messages');
                          },
                        ),
                        _DrawerTile(
                          icon: hi.HeroIcons.bell,
                          label: 'الإشعارات',
                          iconColor: const Color(0xFFF59E0B),
                          onTap: () {
                            context.pop();
                            context.push('/notifications');
                          },
                        ),

                        SizedBox(height: 6.h),
                        const _SectionLabel('المزيد'),
                        // برنامج الإحالة — DISABLED temporarily
                        // _DrawerTile(
                        //   icon: hi.HeroIcons.giftTop,
                        //   label: 'برنامج الإحالة',
                        //   iconColor: const Color(0xFF8B5CF6),
                        //   suffix: _NewBadge(),
                        //   onTap: () {
                        //     context.pop();
                        //     context.push('/referral');
                        //   },
                        // ),
                        _DrawerTile(
                          icon: hi.HeroIcons.cog6Tooth,
                          label: 'الإعدادات',
                          iconColor: AppColors.neutral500,
                          onTap: () {
                            context.pop();
                            context.push('/edit-profile');
                          },
                        ),
                        _DrawerTile(
                          icon: hi.HeroIcons.questionMarkCircle,
                          label: 'المساعدة والدعم',
                          iconColor: const Color(0xFF06B6D4),
                          onTap: () {
                            context.pop();
                            context.push('/support');
                          },
                        ),
                        _DrawerTile(
                          icon: hi.HeroIcons.documentText,
                          label: 'الشروط والأحكام',
                          iconColor: AppColors.neutral400,
                          onTap: () {
                            context.pop();
                            context.push('/terms');
                          },
                        ),
                        _DrawerTile(
                          icon: hi.HeroIcons.shieldCheck,
                          label: 'سياسة الخصوصية',
                          iconColor: AppColors.neutral400,
                          onTap: () {
                            context.pop();
                            context.push('/privacy');
                          },
                        ),

                        SizedBox(height: 14.h),
                      ],
                    ),
                  ),
                ),

                // ── Footer ──────────────────────────────────────────────
                _DrawerFooter(user: user, ref: ref),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// HEADER
// ═══════════════════════════════════════════════
class _DrawerHeader extends ConsumerWidget {
  final dynamic user;
  final bool isStore;
  const _DrawerHeader({required this.user, required this.isStore});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Real counts from providers
    final favCount = ref.watch(favoritesCountProvider);
    final ordersAsync = ref.watch(myOrdersProvider);
    final ordersCount = ordersAsync.when(
      data: (orders) => orders.length,
      loading: () => 0,
      error: (_, __) => 0,
    );
    // Format as Arabic-Indic numerals (٠١٢٣...)
    String toAr(int n) {
      const d = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
      return n.toString().split('').map((c) {
        final i = int.tryParse(c);
        return i != null ? d[i] : c;
      }).join();
    }

    final name = user?['name'] ?? 'ضيفنا الغالي';
    final email = user?['email'] ?? '';
    final initial = name.isNotEmpty ? name[0] : 'م';

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            AppColors.primaryLight,
            AppColors.primaryColor,
            AppColors.primaryDark,
          ],
        ),
      ),
      child: Stack(
        children: [
          // Dot pattern
          Positioned(
            bottom: 0,
            left: 0,
            child: CustomPaint(
              size: const Size(120, 80),
              painter: _MiniDotPainter(),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20.w, 20.h, 16.w, 20.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Avatar
                    Container(
                      width: 58.w,
                      height: 58.w,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.15),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.5),
                          width: 2,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          initial,
                          style: GoogleFonts.cairo(
                            fontSize: 24.sp,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 14.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: GoogleFonts.cairo(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (email.isNotEmpty)
                            Text(
                              email,
                              style: GoogleFonts.cairo(
                                fontSize: 11.sp,
                                color: Colors.white.withValues(alpha: 0.75),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            )
                          else
                            Text(
                              'سجّل دخولك للاستمتاع بكل الميزات',
                              style: GoogleFonts.cairo(
                                fontSize: 11.sp,
                                color: Colors.white.withValues(alpha: 0.8),
                              ),
                            ),
                        ],
                      ),
                    ),
                    // Close
                    GestureDetector(
                      onTap: () => context.pop(),
                      child: Container(
                        padding: EdgeInsets.all(8.w),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const hi.HeroIcon(
                          hi.HeroIcons.xMark,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                  ],
                ),
                if (user != null) ...[
                  SizedBox(height: 16.h),
                  // Stats Row
                  Container(
                    padding:
                        EdgeInsets.symmetric(vertical: 10.h, horizontal: 14.w),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _StatChip(
                          label: 'طلباتي',
                          value: toAr(ordersCount),
                          icon: hi.HeroIcons.shoppingBag,
                          onTap: () {
                            context.pop();
                            context.go('/orders');
                          },
                        ),
                        Container(
                          width: 1,
                          height: 30,
                          color: Colors.white.withValues(alpha: 0.25),
                        ),
                        _StatChip(
                          label: 'مفضلتي',
                          value: toAr(favCount),
                          icon: hi.HeroIcons.heart,
                          onTap: () {
                            context.pop();
                            context.go('/favorites');
                          },
                        ),
                        Container(
                          width: 1,
                          height: 30,
                          color: Colors.white.withValues(alpha: 0.25),
                        ),
                        // نقاطي — DISABLED (referral system off)
                        // _StatChip(
                        //   label: 'نقاطي',
                        //   value: '٠',
                        //   icon: hi.HeroIcons.star,
                        //   onTap: () {
                        //     context.pop();
                        //     context.push('/referral');
                        //   },
                        // ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final hi.HeroIcons icon;
  final VoidCallback onTap;

  const _StatChip({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          hi.HeroIcon(icon, color: Colors.white, size: 18),
          SizedBox(height: 3.h),
          Text(
            value,
            style: GoogleFonts.cairo(
              fontSize: 14.sp,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
          Text(
            label,
            style: GoogleFonts.cairo(
              fontSize: 10.sp,
              color: Colors.white.withValues(alpha: 0.75),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// ROLE BANNER
// ═══════════════════════════════════════════════
class _RoleBanner extends StatelessWidget {
  final bool isStore;
  final bool isAdmin;
  const _RoleBanner({required this.isStore, required this.isAdmin});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (isStore)
          _BannerCard(
            gradient: const LinearGradient(
              colors: [Color(0xFF0891B2), Color(0xFF0E7490)],
            ),
            icon: hi.HeroIcons.chartBar,
            title: 'لوحة تحكم المتجر',
            subtitle: 'إدارة منتجاتك وطلباتك',
            onTap: () {
              context.pop();
              context.go('/merchant');
            },
          ),
        if (isStore && isAdmin) SizedBox(height: 8.h),
        if (isAdmin)
          _BannerCard(
            gradient: const LinearGradient(
              colors: [Color(0xFF7C3AED), Color(0xFF6D28D9)],
            ),
            icon: hi.HeroIcons.shieldCheck,
            title: 'لوحة تحكم المشرف',
            subtitle: 'إدارة النظام والمستخدمين',
            onTap: () {
              context.pop();
              context.go('/admin');
            },
          ),
      ],
    );
  }
}

class _BannerCard extends StatelessWidget {
  final LinearGradient gradient;
  final hi.HeroIcons icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _BannerCard({
    required this.gradient,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(14.r),
          boxShadow: [
            BoxShadow(
              color: gradient.colors.first.withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            hi.HeroIcon(icon, color: Colors.white, size: 22),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.cairo(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.cairo(
                      fontSize: 11.sp,
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ),
            const hi.HeroIcon(
              hi.HeroIcons.chevronLeft,
              color: Colors.white,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// SECTION LABEL
// ═══════════════════════════════════════════════
class _SectionLabel extends StatelessWidget {
  final String title;
  const _SectionLabel(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(right: 10.w, bottom: 6.h, top: 10.h),
      child: Text(
        title,
        style: GoogleFonts.cairo(
          fontSize: 11.sp,
          fontWeight: FontWeight.w700,
          color: AppColors.neutral400,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// DRAWER TILE
// ═══════════════════════════════════════════════
class _DrawerTile extends StatelessWidget {
  final hi.HeroIcons icon;
  final String label;
  final Color iconColor;
  final VoidCallback onTap;
  final bool isActive;
  final String? badge;

  const _DrawerTile({
    required this.icon,
    required this.label,
    required this.iconColor,
    required this.onTap,
    this.isActive = false,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 4.h),
      child: Material(
        color: isActive
            ? AppColors.primaryColor.withValues(alpha: 0.07)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(13.r),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(13.r),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
            child: Row(
              children: [
                // Icon box
                Container(
                  width: 36.w,
                  height: 36.w,
                  decoration: BoxDecoration(
                    color: isActive
                        ? iconColor.withValues(alpha: 0.15)
                        : iconColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Center(
                    child: hi.HeroIcon(
                      icon,
                      size: 18,
                      color: iconColor,
                    ),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Text(
                    label,
                    style: GoogleFonts.cairo(
                      fontSize: 14.sp,
                      fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                      color: isActive
                          ? AppColors.primaryColor
                          : AppColors.neutral800,
                    ),
                  ),
                ),
                if (badge != null)
                  Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                    decoration: BoxDecoration(
                      color: AppColors.primaryColor,
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                    child: Text(
                      badge!,
                      style: GoogleFonts.cairo(
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  )
                else
                  const hi.HeroIcon(
                    hi.HeroIcons.chevronLeft,
                    size: 14,
                    color: AppColors.neutral300,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// FOOTER
// ═══════════════════════════════════════════════
class _DrawerFooter extends StatelessWidget {
  final dynamic user;
  final WidgetRef ref;
  const _DrawerFooter({required this.user, required this.ref});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 14.h),
      decoration: const BoxDecoration(
        color: AppColors.neutral50,
        border: Border(
          top: BorderSide(color: AppColors.neutral200, width: 1),
        ),
      ),
      child: Column(
        children: [
          if (user != null) ...[
            // Logout
            GestureDetector(
              onTap: () async {
                await ref.read(authProvider.notifier).logout();
                if (context.mounted) context.pop();
              },
              child: Container(
                padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 16.w),
                decoration: BoxDecoration(
                  color: AppColors.error50,
                  borderRadius: BorderRadius.circular(13.r),
                  border: Border.all(color: AppColors.error100),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const hi.HeroIcon(
                      hi.HeroIcons.arrowLeftOnRectangle,
                      color: AppColors.errorColor,
                      size: 18,
                    ),
                    SizedBox(width: 8.w),
                    Text(
                      'تسجيل الخروج',
                      style: GoogleFonts.cairo(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColors.errorColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            // Login / Register
            GestureDetector(
              onTap: () {
                context.pop();
                context.push('/login');
              },
              child: Container(
                padding: EdgeInsets.symmetric(vertical: 13.h, horizontal: 16.w),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      AppColors.primaryLight,
                      AppColors.primaryColor,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(13.r),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryColor.withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const hi.HeroIcon(hi.HeroIcons.arrowRightOnRectangle,
                        color: Colors.white, size: 18),
                    SizedBox(width: 8.w),
                    Text(
                      'تسجيل الدخول / إنشاء حساب',
                      style: GoogleFonts.cairo(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          SizedBox(height: 10.h),
          Text(
            'Lynk © 2025',
            style: GoogleFonts.cairo(
              fontSize: 10.sp,
              color: AppColors.neutral400,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// DECORATIVE DOT PAINTER
// ═══════════════════════════════════════════════
class _MiniDotPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;
    const spacing = 14.0;
    const radius = 2.0;
    for (double x = 0; x < size.width; x += spacing) {
      for (double y = 0; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_MiniDotPainter old) => false;
}
