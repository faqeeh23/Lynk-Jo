import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/profile_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/haptics.dart';
import '../../shared/widgets/login_prompt.dart';
import '../../shared/widgets/glass_container.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
// import 'referral_screen.dart'; // F15 — DISABLED

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;

    if (!authState.isAuthenticated || user == null) {
      return const LoginPrompt(
        title: "حسابك الشخصي",
        message: "سجل دخولك للوصول إلى ملفك الشخصي ومفضلاتك",
        icon: HeroIcons.user,
      );
    }

    final statsAsync = ref.watch(profileStatsProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Premium Mesh Background
          const _MeshBackground(),

          SafeArea(
            child: RefreshIndicator(
              onRefresh: () async => ref.invalidate(profileStatsProvider),
              color: AppColors.primary500,
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics()),
                slivers: [
                  // App Bar
                  _buildAppBar(context),

                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: 20.w),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        SizedBox(height: 10.h),

                        // Glass User Card
                        _GlassUserCard(user: user),
                        SizedBox(height: 24.h),

                        // Animated Stats
                        statsAsync.when(
                          data: (stats) => _StatsSection(
                            favorites: stats.favoritesCount,
                            following: stats.followingCount,
                          ),
                          loading: () => const _StatsSection(
                              favorites: 0, following: 0, isLoading: true),
                          error: (_, __) => const SizedBox.shrink(),
                        ),
                        SizedBox(height: 32.h),

                        // Admin Panel (If admin)
                        if (user['admin'] == true ||
                            user['role'] == 'admin' ||
                            user['position'] == 'admin')
                          const _AdminPanel(),

                        // Merchant Panel (If applicable)
                        if (user['position'] == 'store' ||
                            user['role'] == 'store')
                          const _MerchantPanel(),

                        // Menu Sections
                        _MenuSection(
                          title: "الحساب",
                          items: [
                            _MenuItem(
                              label: "تعديل الملف الشخصي",
                              icon: HeroIcons.userCircle,
                              onTap: () => context.push('/edit-profile'),
                            ),
                            _MenuItem(
                              label: "طلباتي",
                              icon: HeroIcons.shoppingBag,
                              onTap: () => context.push('/my-orders'),
                            ),
                            _MenuItem(
                              label: "العناوين المحفوظة",
                              icon: HeroIcons.mapPin,
                              onTap: () => context.push('/saved-addresses'),
                            ),
                            _MenuItem(
                              label: "مفضلاتي",
                              icon: HeroIcons.heart,
                              onTap: () => context.push('/favorites'),
                            ),
                            _MenuItem(
                              label: "المتاجر المتابعة",
                              icon: HeroIcons.buildingStorefront,
                              onTap: () => context.push('/following'),
                            ),
                            // F15: Referral — DISABLED temporarily
                            // _MenuItem(
                            //   label: "برنامج الإحالة",
                            //   icon: HeroIcons.gift,
                            //   onTap: () => Navigator.push(
                            //     context,
                            //     MaterialPageRoute(
                            //       builder: (_) => const ReferralScreen(),
                            //     ),
                            //   ),
                            // ),
                          ],
                        ),

                        SizedBox(height: 24.h),

                        _MenuSection(
                          title: "الإعدادات والدعم",
                          items: [
                            _MenuItem(
                              label: "مركز المساعدة",
                              icon: HeroIcons.questionMarkCircle,
                              onTap: () => context.push('/support'),
                            ),
                            _MenuItem(
                              label: "من نحن",
                              icon: HeroIcons.informationCircle,
                              onTap: () => context.push('/about'),
                            ),
                            _MenuItem(
                              label: "سياسة الخصوصية",
                              icon: HeroIcons.shieldCheck,
                              onTap: () => context.push('/privacy'),
                            ),
                            _MenuItem(
                              label: "الشروط والأحكام",
                              icon: HeroIcons.documentText,
                              onTap: () => context.push('/terms'),
                            ),
                            _MenuItem(
                              label: "تسجيل الخروج",
                              icon: HeroIcons.arrowRightOnRectangle,
                              isDestructive: true,
                              onTap: () => _showLogoutDialog(context, ref),
                            ),
                            _MenuItem(
                              label: "حذف الحساب",
                              icon: HeroIcons.trash,
                              isDestructive: true,
                              onTap: () =>
                                  _showDeleteAccountDialog(context, ref),
                            ),
                          ],
                        ),

                        SizedBox(height: 48.h),

                        // Version Tag
                        Center(
                          child: Text(
                            "النسخة الماسية 1.0.0",
                            style: GoogleFonts.cairo(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                              color: AppColors.neutral400,
                            ),
                          ),
                        ),
                        SizedBox(
                            height: 80 + MediaQuery.of(context).padding.bottom),
                      ]),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return SliverAppBar(
      floating: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      titleSpacing: 20,
      centerTitle: false,
      title: Text(
        "حسابي",
        style: GoogleFonts.cairo(
          fontSize: 24.sp,
          fontWeight: FontWeight.w900,
          color: AppColors.neutral900,
          letterSpacing: -0.5,
        ),
      ),
      actions: [
        IconButton(
          onPressed: () => context.push('/notifications'),
          icon: const HeroIcon(HeroIcons.bell, size: 24),
          color: AppColors.neutral700,
        ),
        SizedBox(width: 10.w),
      ],
    );
  }

  void _showLogoutDialog(BuildContext context, WidgetRef ref) {
    AppHaptics.mediumImpact();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(24.r)),
        title: Text("تسجيل الخروج",
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
        content: Text("هل أنت متأكد من رغبتك في تسجيل الخروج؟",
            style: GoogleFonts.cairo()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text("إلغاء",
                style: GoogleFonts.cairo(color: AppColors.neutral500)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(authProvider.notifier).logout();
            },
            child: Text("خروج",
                style: GoogleFonts.cairo(
                    color: AppColors.error500, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog(BuildContext context, WidgetRef ref) {
    AppHaptics.mediumImpact();
    final confirmController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final isConfirmed = confirmController.text == 'حذف';
          return AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24.r)),
            title: Row(
              children: [
                const Icon(Icons.warning_amber_rounded,
                    color: Colors.red, size: 28),
                SizedBox(width: 8.w),
                Text("حذف الحساب نهائياً",
                    style: GoogleFonts.cairo(
                        fontWeight: FontWeight.bold,
                        color: Colors.red,
                        fontSize: 18.sp)),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "سيتم حذف حسابك وجميع بياناتك بشكل نهائي ولا يمكن التراجع عن هذا الإجراء.",
                  style: GoogleFonts.cairo(
                      fontSize: 14.sp, color: AppColors.neutral700),
                ),
                SizedBox(height: 8.h),
                Text(
                  "يشمل ذلك: المفضلات، المتابعات، الطلبات، المنتجات، والمحادثات.",
                  style: GoogleFonts.cairo(
                      fontSize: 13.sp, color: AppColors.neutral500),
                ),
                SizedBox(height: 16.h),
                Text(
                  'اكتب "حذف" للتأكيد:',
                  style: GoogleFonts.cairo(
                      fontSize: 13.sp, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8.h),
                TextField(
                  controller: confirmController,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.cairo(fontSize: 16.sp),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'حذف',
                    hintStyle: GoogleFonts.cairo(color: AppColors.neutral300),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                      borderSide: const BorderSide(color: Colors.red, width: 1),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                      borderSide: const BorderSide(color: Colors.red, width: 2),
                    ),
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text("إلغاء",
                    style: GoogleFonts.cairo(color: AppColors.neutral500)),
              ),
              TextButton(
                onPressed: isConfirmed
                    ? () async {
                        Navigator.pop(ctx);
                        // Show loading
                        showDialog(
                          context: context,
                          barrierDismissible: false,
                          builder: (_) =>
                              const Center(child: CircularProgressIndicator()),
                        );
                        await ref.read(authProvider.notifier).deleteAccount();
                        if (context.mounted) {
                          Navigator.of(context).pop(); // Close loading
                          context.go('/');
                        }
                      }
                    : null,
                child: Text("حذف الحساب",
                    style: GoogleFonts.cairo(
                        color: isConfirmed ? Colors.red : AppColors.neutral300,
                        fontWeight: FontWeight.bold)),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MeshBackground extends StatelessWidget {
  const _MeshBackground();

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Stack(
        children: [
          Positioned(
            top: -100,
            left: -50,
            child: Container(
              width: 400,
              height: 400,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary100.withValues(alpha: 0.4),
              ),
            ),
          ),
          Positioned(
            bottom: -50,
            right: -50,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFE0E7FF).withValues(alpha: 0.5),
              ),
            ),
          ),
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 80, sigmaY: 80),
              child: Container(color: Colors.transparent),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassUserCard extends StatelessWidget {
  final Map<String, dynamic> user;
  const _GlassUserCard({required this.user});

  @override
  Widget build(BuildContext context) {
    final photoUrl = user['photoURL'] ?? user['photo_url'];
    final name = user['name'] ?? user['displayName'] ?? 'ضيفنا الغالي';
    final email = user['email'] ?? '';

    return GlassContainer(
      padding: EdgeInsets.all(24.w),
      borderRadius: 28,
      opacity: 0.1,
      child: Column(
        children: [
          // Profile Image
          Container(
            padding: EdgeInsets.all(4.w),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: CircleAvatar(
              radius: 45,
              backgroundColor: AppColors.neutral200,
              backgroundImage: photoUrl != null ? NetworkImage(photoUrl) : null,
              child: photoUrl == null
                  ? const HeroIcon(HeroIcons.user,
                      size: 40, color: Colors.white)
                  : null,
            ),
          ),
          SizedBox(height: 16.h),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.cairo(
                fontSize: 22.sp,
                fontWeight: FontWeight.w900,
                color: AppColors.neutral900,
                letterSpacing: -0.3),
          ),
          SizedBox(height: 4.h),
          Text(
            email,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.cairo(
                fontSize: 14.sp,
                color: AppColors.neutral500,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.2),
          ),
          SizedBox(height: 20.h),

          // Action Buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _UserActionChip(
                label: "تعديل",
                icon: HeroIcons.pencilSquare,
                onTap: () => context.push('/edit-profile'),
              ),
              SizedBox(width: 12.w),
              _UserActionChip(
                label: "مشاركة",
                icon: HeroIcons.share,
                onTap: () {
                  SharePlus.instance.share(
                    ShareParams(
                      text:
                          'تسوّق معي على لينك - أفضل تطبيق تسوق في الأردن 🛍️\nhttps://www.lynkjo.com',
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UserActionChip extends StatelessWidget {
  final String label;
  final HeroIcons icon;
  final VoidCallback onTap;

  const _UserActionChip(
      {required this.label, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12.r),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 3)),
          ],
        ),
        child: Row(
          children: [
            HeroIcon(icon, size: 16, color: AppColors.primaryColor),
            SizedBox(width: 8.w),
            Text(label,
                style: GoogleFonts.cairo(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.bold,
                    color: AppColors.neutral800)),
          ],
        ),
      ),
    );
  }
}

class _StatsSection extends StatelessWidget {
  final int favorites;
  final int following;
  final bool isLoading;

  const _StatsSection(
      {required this.favorites,
      required this.following,
      this.isLoading = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatBox(
            label: "المفضلة",
            value: favorites,
            icon: HeroIcons.heart,
            color: Colors.red,
            isLoading: isLoading,
          ),
        ),
        SizedBox(width: 20.w),
        Expanded(
          child: _StatBox(
            label: "المتابعة",
            value: following,
            icon: HeroIcons.buildingStorefront,
            color: AppColors.primaryColor,
            isLoading: isLoading,
          ),
        ),
      ],
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final int value;
  final HeroIcons icon;
  final Color color;
  final bool isLoading;

  const _StatBox(
      {required this.label,
      required this.value,
      required this.icon,
      required this.color,
      required this.isLoading});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 18.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24.r),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 16,
              offset: const Offset(0, 8)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HeroIcon(icon, color: color, size: 24),
          SizedBox(height: 12.h),
          if (isLoading)
            const SizedBox(
                height: 30,
                width: 30,
                child: CircularProgressIndicator(strokeWidth: 2))
          else
            Text("$value",
                style: GoogleFonts.cairo(
                    fontSize: 26.sp,
                    fontWeight: FontWeight.w900,
                    color: AppColors.neutral900)),
          Text(label,
              style: GoogleFonts.cairo(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.bold,
                  color: AppColors.neutral500)),
        ],
      ),
    );
  }
}

class _AdminPanel extends StatelessWidget {
  const _AdminPanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 24.h),
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFFDC2626),
            Color(0xFF991B1B)
          ], // Red gradient for admin
        ),
        borderRadius: BorderRadius.circular(24.r),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFDC2626).withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(12.w),
                decoration: const BoxDecoration(
                  color: Colors.white24,
                  shape: BoxShape.circle,
                ),
                child: const HeroIcon(
                  HeroIcons.shieldCheck,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              SizedBox(width: 16.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "لوحة تحكم المشرف",
                      style: GoogleFonts.cairo(
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      "إدارة التطبيق والإحصائيات",
                      style: GoogleFonts.cairo(
                        fontSize: 12.sp,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: () => context.push('/admin'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFFDC2626),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r)),
                  padding: EdgeInsets.symmetric(horizontal: 16.w),
                ),
                child: Text("دخول",
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          SizedBox(height: 16.h),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => context.push('/admin/banners'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFFDC2626),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    padding: EdgeInsets.symmetric(vertical: 12.h),
                  ),
                  icon: const HeroIcon(HeroIcons.photo, size: 18),
                  label: Text(
                    "البنرات",
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => context.push('/admin/stats'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white24,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    padding: EdgeInsets.symmetric(vertical: 12.h),
                  ),
                  icon: const HeroIcon(HeroIcons.chartBar, size: 18),
                  label: Text(
                    "الإحصائيات",
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MerchantPanel extends StatelessWidget {
  const _MerchantPanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 32.h),
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [AppColors.primary600, AppColors.primary800]),
        borderRadius: BorderRadius.circular(24.r),
        boxShadow: [
          BoxShadow(
              color: AppColors.primary500.withValues(alpha: 0.3),
              blurRadius: 20,
              offset: const Offset(0, 10)),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(12.w),
            decoration: const BoxDecoration(
                color: Colors.white24, shape: BoxShape.circle),
            child: const HeroIcon(HeroIcons.chartPie,
                color: Colors.white, size: 28),
          ),
          SizedBox(width: 16.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("لوحة تحكم المتجر",
                    style: GoogleFonts.cairo(
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w900,
                        color: Colors.white)),
                Text("إدارة المنتجات والمبيعات",
                    style: GoogleFonts.cairo(
                        fontSize: 12.sp, color: Colors.white70)),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () => context.push('/merchant'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primary700,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r)),
              padding: EdgeInsets.symmetric(horizontal: 16.w),
            ),
            child: Text("دخول",
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}

class _MenuSection extends StatelessWidget {
  final String title;
  final List<_MenuItem> items;
  const _MenuSection({required this.title, required this.items});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(right: 4.w, bottom: 12.h),
          child: Text(title,
              style: GoogleFonts.cairo(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w800,
                  color: AppColors.neutral400)),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24.r),
            border: Border.all(color: AppColors.neutral100),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: items.asMap().entries.map((entry) {
              final isLast = entry.key == items.length - 1;
              return Column(
                children: [
                  entry.value,
                  if (!isLast)
                    const Divider(
                        height: 1, color: AppColors.neutral100, indent: 50),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _MenuItem extends StatelessWidget {
  final String label;
  final String? subtitle;
  final HeroIcons icon;
  final VoidCallback onTap;
  final bool isDestructive;

  const _MenuItem(
      {required this.label,
      this.subtitle,
      required this.icon,
      required this.onTap,
      this.isDestructive = false});

  @override
  Widget build(BuildContext context) {
    final color = isDestructive ? AppColors.error500 : AppColors.neutral800;
    return ListTile(
      onTap: onTap,
      leading: HeroIcon(icon, color: color.withValues(alpha: 0.7), size: 22),
      title: Text(label,
          style: GoogleFonts.cairo(
              fontSize: 14.sp, fontWeight: FontWeight.w600, color: color)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (subtitle != null)
            Text(subtitle!,
                style: GoogleFonts.cairo(
                    fontSize: 13.sp, color: AppColors.neutral400)),
          SizedBox(width: 8.w),
          const Icon(Icons.arrow_forward_ios_rounded,
              size: 14, color: AppColors.neutral300),
        ],
      ),
    );
  }
}
