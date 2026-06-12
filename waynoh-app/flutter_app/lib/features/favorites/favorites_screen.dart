import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../core/providers/auth_state_provider.dart';
import '../../core/providers/favorites_provider.dart';
import '../../core/exceptions/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/cards/product_card.dart';
import '../../shared/widgets/login_prompt.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoggedIn = ref.watch(isLoggedInProvider);
    final favoritesAsync = ref.watch(favoritesProvider);

    if (!isLoggedIn) {
      return const LoginPrompt(
        title: "المفضلة",
        message: "قم بتسجيل الدخول لعرض المنتجات التي قمت بحفظها",
        icon: HeroIcons.heart,
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      body: Column(
        children: [
          // ─── Premium Header ───────────────────────────────────────
          _buildHeader(context, favoritesAsync),

          // ─── Content ──────────────────────────────────────────────
          Expanded(
            child: favoritesAsync.when(
              data: (favorites) {
                if (favorites.isEmpty) {
                  return _EmptyFavorites(onExplore: () => context.go('/'));
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    await ref.read(favoritesProvider.notifier).refresh();
                  },
                  color: AppColors.primary500,
                  backgroundColor: Colors.white,
                  strokeWidth: 2.5,
                  child: GridView.builder(
                    padding: EdgeInsets.fromLTRB(14.w, 16.h, 14.w, 100.h),
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 200,
                      childAspectRatio: 0.48,
                      crossAxisSpacing: 12.w,
                      mainAxisSpacing: 14.h,
                    ),
                    itemCount: favorites.length,
                    itemBuilder: (ctx, index) {
                      final product = favorites[index];
                      return ProductCard(
                        product: product,
                        heroTagSuffix: '_fav_$index',
                        onFavoriteToggle: () async {
                          try {
                            await ref
                                .read(favoritesProvider.notifier)
                                .removeFromFavorites(product.id);

                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).clearSnackBars();
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(
                                  content: Row(
                                    children: [
                                      const Icon(Icons.check_circle_outline,
                                          color: Colors.white, size: 20),
                                      SizedBox(width: 8.w),
                                      Expanded(
                                        child: Text(
                                          'تم إزالة ${product.nameAr} من المفضلة',
                                          style: GoogleFonts.cairo(
                                            fontSize: 13.sp,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  duration: const Duration(seconds: 2),
                                  behavior: SnackBarBehavior.floating,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12.r),
                                  ),
                                  backgroundColor: const Color(0xFF334155),
                                  margin:
                                      EdgeInsets.fromLTRB(16.w, 0, 16.w, 20.h),
                                ),
                              );
                            }
                          } catch (e) {
                            if (ctx.mounted) {
                              final errorMsg = e is ApiException
                                  ? e.arabicMessage
                                  : 'حدث خطأ أثناء إزالة المنتج';
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(
                                  content: Row(
                                    children: [
                                      const Icon(Icons.error_outline,
                                          color: Colors.white, size: 20),
                                      SizedBox(width: 8.w),
                                      Expanded(
                                        child: Text(
                                          errorMsg,
                                          style: GoogleFonts.cairo(),
                                        ),
                                      ),
                                    ],
                                  ),
                                  backgroundColor: AppColors.error500,
                                  duration: const Duration(seconds: 3),
                                  behavior: SnackBarBehavior.floating,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12.r),
                                  ),
                                  margin:
                                      EdgeInsets.fromLTRB(16.w, 0, 16.w, 20.h),
                                ),
                              );
                            }
                          }
                        },
                        onTap: () => context.push('/product/${product.id}'),
                      );
                    },
                  ),
                );
              },
              loading: () => _buildLoadingShimmer(),
              error: (error, stack) {
                final errorMsg = error is ApiException
                    ? error.arabicMessage
                    : 'حدث خطأ في تحميل المفضلات';
                return _buildErrorState(errorMsg, ref);
              },
            ),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════
  // HEADER
  // ═════════════════════════════════════════════════════════════════════

  Widget _buildHeader(BuildContext context, AsyncValue<List> favoritesAsync) {
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 8.h,
        bottom: 18.h,
        left: 20.w,
        right: 20.w,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF3B5998), Color(0xFF2C4A82)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF3B5998).withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Back button
            _buildCircleButton(
              icon: Icons.arrow_forward_rounded,
              onTap: () => Navigator.of(context).maybePop(),
            ),

            // Title + Badge
            Row(
              children: [
                favoritesAsync.when(
                  data: (favorites) => favorites.isNotEmpty
                      ? Container(
                          margin: EdgeInsets.only(left: 10.w),
                          padding: EdgeInsets.symmetric(
                              horizontal: 10.w, vertical: 3.h),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20.r),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Text(
                            "${favorites.length}",
                            style: GoogleFonts.cairo(
                              color: Colors.white,
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                ),
                SizedBox(width: 8.w),
                Text(
                  "المفضلة",
                  style: GoogleFonts.cairo(
                    fontSize: 21.sp,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
                SizedBox(width: 8.w),
                Icon(
                  Icons.favorite_rounded,
                  color: Colors.white.withValues(alpha: 0.7),
                  size: 20.sp,
                ),
              ],
            ),

            // Placeholder for alignment
            SizedBox(width: 40.w),
          ],
        ),
      ),
    );
  }

  Widget _buildCircleButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38.w,
        height: 38.h,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.25),
          ),
        ),
        child: Icon(icon, color: Colors.white, size: 20.sp),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════
  // LOADING SHIMMER
  // ═════════════════════════════════════════════════════════════════════

  Widget _buildLoadingShimmer() {
    return GridView.builder(
      padding: EdgeInsets.fromLTRB(14.w, 16.h, 14.w, 100.h),
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 200,
        childAspectRatio: 0.48,
        crossAxisSpacing: 12.w,
        mainAxisSpacing: 14.h,
      ),
      itemCount: 6,
      itemBuilder: (ctx, index) => _ShimmerCard(),
    );
  }

  // ═════════════════════════════════════════════════════════════════════
  // ERROR STATE
  // ═════════════════════════════════════════════════════════════════════

  Widget _buildErrorState(String errorMsg, WidgetRef ref) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80.w,
              height: 80.h,
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFF87171).withValues(alpha: 0.2),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Icon(
                Icons.wifi_off_rounded,
                size: 36.sp,
                color: const Color(0xFFF87171),
              ),
            ),
            SizedBox(height: 20.h),
            Text(
              'حدث خطأ',
              style: GoogleFonts.cairo(
                fontSize: 20.sp,
                fontWeight: FontWeight.bold,
                color: AppColors.neutral800,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              errorMsg,
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                fontSize: 14.sp,
                color: const Color(0xFF64748B),
                height: 1.6,
              ),
            ),
            SizedBox(height: 24.h),
            ElevatedButton.icon(
              onPressed: () {
                ref.read(favoritesProvider.notifier).refresh();
              },
              icon: const Icon(Icons.refresh_rounded, size: 20),
              label: Text(
                'إعادة المحاولة',
                style: GoogleFonts.cairo(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary500,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(
                  horizontal: 28.w,
                  vertical: 14.h,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.r),
                ),
                elevation: 4,
                shadowColor: AppColors.primary500.withValues(alpha: 0.3),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════
// SHIMMER PLACEHOLDER CARD
// ═════════════════════════════════════════════════════════════════════════

class _ShimmerCard extends StatefulWidget {
  @override
  _ShimmerCardState createState() => _ShimmerCardState();
}

class _ShimmerCardState extends State<_ShimmerCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final shimmerColor = ColorTween(
          begin: const Color(0xFFE2E8F0),
          end: const Color(0xFFF1F5F9),
        ).evaluate(CurvedAnimation(
          parent: _controller,
          curve: Curves.easeInOut,
        ));

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16.r),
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
              // Image placeholder
              Container(
                height: 140.h,
                decoration: BoxDecoration(
                  color: shimmerColor,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(16.r),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(10.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Store name placeholder
                    Container(
                      height: 10.h,
                      width: 70.w,
                      decoration: BoxDecoration(
                        color: shimmerColor,
                        borderRadius: BorderRadius.circular(4.r),
                      ),
                    ),
                    SizedBox(height: 6.h),
                    // Product name placeholder
                    Container(
                      height: 14.h,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: shimmerColor,
                        borderRadius: BorderRadius.circular(4.r),
                      ),
                    ),
                    SizedBox(height: 10.h),
                    // Price placeholder
                    Container(
                      height: 16.h,
                      width: 60.w,
                      decoration: BoxDecoration(
                        color: shimmerColor,
                        borderRadius: BorderRadius.circular(4.r),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════
// EMPTY STATE
// ═════════════════════════════════════════════════════════════════════════

class _EmptyFavorites extends StatelessWidget {
  final VoidCallback onExplore;
  const _EmptyFavorites({required this.onExplore});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.7,
        padding: EdgeInsets.all(30.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Animated Heart Container
            Container(
              width: 130.w,
              height: 130.h,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFF1F2), Color(0xFFFFE4E6)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFF87171).withValues(alpha: 0.15),
                    blurRadius: 30,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Center(
                child: HeroIcon(
                  HeroIcons.heart,
                  style: HeroIconStyle.outline,
                  size: 60.sp,
                  color: const Color(0xFFF87171),
                ),
              ),
            ),

            SizedBox(height: 28.h),

            Text(
              "لا توجد مفضلات بعد",
              style: GoogleFonts.cairo(
                fontSize: 22.sp,
                fontWeight: FontWeight.w800,
                color: AppColors.neutral800,
              ),
            ),

            SizedBox(height: 10.h),

            Text(
              "اكتشف المنتجات واضغط على ♥ لحفظها هنا",
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                fontSize: 14.sp,
                color: const Color(0xFF94A3B8),
                height: 1.6,
              ),
            ),

            SizedBox(height: 32.h),

            // CTA Button
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16.r),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary500.withValues(alpha: 0.3),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: onExplore,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary500,
                  foregroundColor: Colors.white,
                  padding:
                      EdgeInsets.symmetric(horizontal: 32.w, vertical: 16.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16.r),
                  ),
                  elevation: 0,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.explore_rounded,
                        color: Colors.white, size: 20.sp),
                    SizedBox(width: 10.w),
                    Text(
                      "تصفح المنتجات",
                      style: GoogleFonts.cairo(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
