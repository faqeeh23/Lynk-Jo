// lib/features/discounts/discounts_screen.dart
// صفحة التخفيضات – تصميم premium بألوان نارية

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart' as hi;
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../core/providers/discounts_provider.dart';
import '../../core/theme/app_colors.dart';

// ── Brand colours for the Sales page ──────────────────────────────────
const _kFireA = Color(0xFFFF416C);
const _kFireB = Color(0xFFFF8C00);

const _kGoldBadge = Color(0xFFFFD700);
const _kBg = Color(0xFFFFF8F5);

// ═══════════════════════════════════════════════════════════════════════
// MAIN SCREEN
// ═══════════════════════════════════════════════════════════════════════

class DiscountsScreen extends HookConsumerWidget {
  const DiscountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final discountsAsync = ref.watch(discountsProvider);
    final searchCtrl = useTextEditingController();
    final search = useState('');
    final scrollCtrl = useScrollController();
    final isScrolled = useState(false);

    useEffect(() {
      searchCtrl.addListener(() => search.value = searchCtrl.text);
      scrollCtrl.addListener(() {
        isScrolled.value = scrollCtrl.offset > 80;
      });
      return null;
    }, []);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _kBg,
        body: CustomScrollView(
          controller: scrollCtrl,
          physics: const BouncingScrollPhysics(),
          slivers: [
            // ── Header يتحرك مع الـ scroll ──────────────────────────
            SliverToBoxAdapter(
              child: _FullHeader(
                searchCtrl: searchCtrl,
                onBack: () => context.pop(),
              ),
            ),

            // ── المحتوى ──────────────────────────────────────────────
            discountsAsync.when(
              loading: () => SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, i) => const _StoreBoxSkeleton(),
                  childCount: 3,
                ),
              ),
              error: (e, _) => SliverFillRemaining(
                child:
                    _ErrorState(onRetry: () => ref.refresh(discountsProvider)),
              ),
              data: (stores) {
                final filtered = search.value.isEmpty
                    ? stores
                    : stores
                        .where((s) => s.name
                            .toLowerCase()
                            .contains(search.value.toLowerCase()))
                        .toList();

                if (filtered.isEmpty) {
                  return const SliverFillRemaining(child: _EmptyState());
                }

                return SliverPadding(
                  padding:
                      EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (ctx, i) =>
                          _StoreDiscountBox(store: filtered[i], rank: i),
                      childCount: filtered.length,
                    ),
                  ),
                );
              },
            ),

            SliverToBoxAdapter(child: SizedBox(height: 40.h)),
          ],
        ),
      ),
    );
  }
}

// ─── Full Header (SliverToBoxAdapter — avoids FlexibleSpaceBar clipping) ───

class _FullHeader extends StatelessWidget {
  final TextEditingController searchCtrl;
  final VoidCallback onBack;
  const _FullHeader({required this.searchCtrl, required this.onBack});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Color(0xFFFF1744),
            Color(0xFFFF416C),
            Color(0xFFFF8C00),
          ],
          stops: [0.0, 0.5, 1.0],
        ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Decorative orbs
          const Positioned(
            top: -10,
            left: -20,
            child: _GlowCircle(size: 160, color: Colors.white, opacity: 0.07),
          ),
          const Positioned(
            bottom: 30,
            right: -10,
            child: _GlowCircle(size: 100, color: _kGoldBadge, opacity: 0.18),
          ),
          // Content
          Padding(
            padding: EdgeInsets.fromLTRB(20.w, top + 16.h, 20.w, 16.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Back button
                GestureDetector(
                  onTap: onBack,
                  child: Container(
                    padding: EdgeInsets.all(9.w),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.28)),
                    ),
                    child: const hi.HeroIcon(
                      hi.HeroIcons.arrowRight,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
                SizedBox(height: 14.h),
                // Gold badge
                Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 12.w, vertical: 5.h),
                  decoration: BoxDecoration(
                    color: _kGoldBadge.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(30.r),
                    border: Border.all(
                        color: _kGoldBadge.withValues(alpha: 0.5), width: 1),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('✨', style: TextStyle(fontSize: 12.sp)),
                      SizedBox(width: 5.w),
                      Text(
                        'عروض حصرية من متاجر مختارة',
                        style: GoogleFonts.cairo(
                          color: _kGoldBadge,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.sp,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 10.h),
                // Title
                Text(
                  'تخفيضات المتاجر 🔥',
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 26.sp,
                    height: 1.2,
                    shadows: [
                      Shadow(
                        color: Colors.black.withValues(alpha: 0.18),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                ),
                Text(
                  'أفضل العروض من أبرز المتاجر',
                  style: GoogleFonts.cairo(
                    color: Colors.white.withValues(alpha: 0.75),
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: 14.h),
                // Search bar (fully inside gradient — no white bg)
                _SearchBar(controller: searchCtrl),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowCircle extends StatelessWidget {
  final double size;
  final Color color;
  final double opacity;
  const _GlowCircle(
      {required this.size, required this.color, required this.opacity});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            color.withValues(alpha: opacity),
            color.withValues(alpha: 0),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// SEARCH BAR
// ═══════════════════════════════════════════════════════════════════════

class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  const _SearchBar({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46.h,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(14.r),
        border:
            Border.all(color: Colors.white.withValues(alpha: 0.35), width: 1.2),
      ),
      child: TextField(
        controller: controller,
        style: GoogleFonts.cairo(color: Colors.white, fontSize: 14.sp),
        textAlign: TextAlign.right,
        cursorColor: Colors.white,
        decoration: InputDecoration(
          hintText: 'ابحث عن متجر...',
          hintStyle: GoogleFonts.cairo(
            color: Colors.white.withValues(alpha: 0.6),
            fontSize: 13.sp,
          ),
          // إلغاء خلفية الـ Theme تماماً
          filled: true,
          fillColor: Colors.transparent,
          // إلغاء جميع الحدود
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14.r),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14.r),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14.r),
            borderSide: BorderSide.none,
          ),
          contentPadding:
              EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
          prefixIcon: Padding(
            padding: EdgeInsets.all(12.w),
            child: const hi.HeroIcon(
              hi.HeroIcons.magnifyingGlass,
              color: Colors.white,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// STORE DISCOUNT BOX
// ═══════════════════════════════════════════════════════════════════════

class _StoreDiscountBox extends StatelessWidget {
  final StoreDiscounts store;
  final int rank;
  const _StoreDiscountBox({required this.store, required this.rank});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 20.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22.r),
        boxShadow: [
          BoxShadow(
            color: _kFireA.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──────────────────────────────────────────────────
          _StoreHeader(store: store, rank: rank),

          // ── Products ────────────────────────────────────────────────
          SizedBox(
            height: 215.h,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 12.h),
              itemCount: store.products.length,
              itemBuilder: (ctx, i) => _ProductCard(product: store.products[i]),
            ),
          ),

          // ── Footer ──────────────────────────────────────────────────
          Padding(
            padding: EdgeInsets.fromLTRB(14.w, 0, 14.w, 14.h),
            child: GestureDetector(
              onTap: () => context.push('/store/${store.id}'),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(vertical: 12.h),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_kFireA, _kFireB],
                    begin: Alignment.centerRight,
                    end: Alignment.centerLeft,
                  ),
                  borderRadius: BorderRadius.circular(14.r),
                  boxShadow: [
                    BoxShadow(
                      color: _kFireA.withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'عرض جميع عروض ${store.name}',
                      style: GoogleFonts.cairo(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 13.sp,
                      ),
                    ),
                    SizedBox(width: 8.w),
                    const hi.HeroIcon(
                      hi.HeroIcons.arrowLeft,
                      color: Colors.white,
                      size: 16,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Store Header ──────────────────────────────────────────────────────────

class _StoreHeader extends StatelessWidget {
  final StoreDiscounts store;
  final int rank;
  const _StoreHeader({required this.store, required this.rank});

  @override
  Widget build(BuildContext context) {
    final isTop = rank == 0;
    return GestureDetector(
      onTap: () => context.push('/store/${store.id}'),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
          gradient: LinearGradient(
            begin: Alignment.centerRight,
            end: Alignment.centerLeft,
            colors: isTop
                ? [
                    const Color(0xFFFFF3E0),
                    const Color(0xFFFFF8F0),
                  ]
                : [
                    const Color(0xFFFFF5F5),
                    const Color(0xFFFFFAFA),
                  ],
          ),
        ),
        padding: EdgeInsets.all(14.w),
        child: Row(
          children: [
            // Logo
            Container(
              width: 56.w,
              height: 56.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: isTop
                    ? const LinearGradient(colors: [_kGoldBadge, _kFireB])
                    : const LinearGradient(colors: [_kFireA, _kFireB]),
                boxShadow: [
                  BoxShadow(
                    color:
                        (isTop ? _kGoldBadge : _kFireA).withValues(alpha: 0.35),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Padding(
                padding: EdgeInsets.all(2.5.w),
                child: ClipOval(
                  child: store.logo.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: store.logo,
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) =>
                              _LogoPlaceholder(name: store.name),
                        )
                      : _LogoPlaceholder(name: store.name),
                ),
              ),
            ),
            SizedBox(width: 12.w),
            // Name + offer count
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (isTop) ...[
                        Text('👑', style: TextStyle(fontSize: 14.sp)),
                        SizedBox(width: 4.w),
                      ],
                      Flexible(
                        child: Text(
                          store.name,
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.w900,
                            fontSize: 15.sp,
                            color: AppColors.neutral900,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 3.h),
                  Row(
                    children: [
                      const hi.HeroIcon(
                        hi.HeroIcons.tag,
                        size: 13,
                        color: _kFireA,
                      ),
                      SizedBox(width: 4.w),
                      Text(
                        '${store.totalOffers} عرض متاح',
                        style: GoogleFonts.cairo(
                          fontSize: 12.sp,
                          color: AppColors.neutral500,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Max discount badge
            Container(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_kFireA, _kFireB],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22.r),
                boxShadow: [
                  BoxShadow(
                    color: _kFireA.withValues(alpha: 0.4),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Text(
                    'حتى',
                    style: GoogleFonts.cairo(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 9.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '${store.maxDiscount.toStringAsFixed(0)}%',
                    style: GoogleFonts.cairo(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 18.sp,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    'خصم',
                    style: GoogleFonts.cairo(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 9.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LogoPlaceholder extends StatelessWidget {
  final String name;
  const _LogoPlaceholder({required this.name});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _kFireA.withValues(alpha: 0.15),
      alignment: Alignment.center,
      child: Text(
        name.isNotEmpty ? name[0] : '؟',
        style: GoogleFonts.cairo(
          color: _kFireA,
          fontWeight: FontWeight.w900,
          fontSize: 22.sp,
        ),
      ),
    );
  }
}

// ─── Product Card ──────────────────────────────────────────────────────────

class _ProductCard extends StatelessWidget {
  final DiscountProduct product;
  const _ProductCard({required this.product});

  @override
  Widget build(BuildContext context) {
    final r = 14.r;
    return LayoutBuilder(
      builder: (context, constraints) {
        final h = constraints.maxHeight.isFinite && constraints.maxHeight > 0
            ? constraints.maxHeight
            : 200.h;
        return GestureDetector(
          onTap: () => context.push('/product/${product.id}'),
          child: Container(
            width: 145.w,
            height: h,
            margin: EdgeInsets.only(left: 12.w),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(r),
              border: Border.all(color: const Color(0xFFF1F5F9), width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 62,
                  child: ClipRRect(
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(r)),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        product.image.isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: product.image,
                                fit: BoxFit.cover,
                                errorWidget: (_, __, ___) =>
                                    const _ImagePlaceholder(),
                              )
                            : const _ImagePlaceholder(),
                        Positioned(
                          top: 8.h,
                          right: 8.w,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 9.w, vertical: 3.h),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFB91C1C), Color(0xFFDC2626)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(999),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFB91C1C)
                                      .withValues(alpha: 0.38),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Text(
                              '-${product.discountPercent.toStringAsFixed(0)}%',
                              style: GoogleFonts.cairo(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 9.5.sp,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  flex: 38,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(8.w, 4.h, 8.w, 6.h),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.topRight,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: 129.w),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              product.name,
                              style: GoogleFonts.cairo(
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w800,
                                color: AppColors.neutral900,
                                height: 1.25,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            SizedBox(height: 4.h),
                            if (product.price > 0) ...[
                              Text(
                                '${product.discountedPrice.toStringAsFixed(2)} د.ا',
                                style: GoogleFonts.cairo(
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.primaryColor,
                                ),
                              ),
                              Text(
                                '${product.price.toStringAsFixed(2)} د.ا',
                                style: GoogleFonts.cairo(
                                  fontSize: 9.5.sp,
                                  color: AppColors.neutral400,
                                  decoration: TextDecoration.lineThrough,
                                  decorationColor: AppColors.neutral400,
                                ),
                              ),
                            ] else
                              Container(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 8.w, vertical: 3.h),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFC9A84C)
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: const Color(0xFFC9A84C)
                                        .withValues(alpha: 0.2),
                                  ),
                                ),
                                child: Text(
                                  'اسأل عن السعر',
                                  style: GoogleFonts.cairo(
                                    fontSize: 9.5.sp,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.accentDark,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFFFF0EE),
      child: Center(
        child: hi.HeroIcon(
          hi.HeroIcons.photo,
          size: 32,
          color: _kFireA.withValues(alpha: 0.3),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════
// SKELETON LOADER
// ══════════════════════════════════════════════════════════════════════

class _StoreBoxSkeleton extends StatelessWidget {
  const _StoreBoxSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.fromLTRB(16.w, 0, 16.w, 20.h),
      height: 320.h,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
          ),
        ],
      ),
      child: _ShimmerBox(),
    );
  }
}

class _ShimmerBox extends StatefulWidget {
  @override
  State<_ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<_ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(vsync: this, duration: const Duration(seconds: 1))
          ..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.3, end: 0.7)
        .animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (_, __) => Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22.r),
          color: Color.lerp(const Color(0xFFF5F5F5), const Color(0xFFEEEEEE),
              _animation.value),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════
// EMPTY & ERROR STATES
// ══════════════════════════════════════════════════════════════════════

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(28),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [_kFireA, _kFireB],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
            ),
            child: const hi.HeroIcon(
              hi.HeroIcons.tag,
              color: Colors.white,
              size: 52,
            ),
          ),
          SizedBox(height: 20.h),
          Text(
            'لا توجد عروض حالياً',
            style: GoogleFonts.cairo(
              fontSize: 18.sp,
              fontWeight: FontWeight.w800,
              color: AppColors.neutral700,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            'تابع المتاجر لتصلك أحدث التخفيضات',
            style: GoogleFonts.cairo(
              fontSize: 13.sp,
              color: AppColors.neutral500,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final VoidCallback onRetry;
  const _ErrorState({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const hi.HeroIcon(
            hi.HeroIcons.exclamationCircle,
            size: 52,
            color: _kFireA,
          ),
          SizedBox(height: 16.h),
          Text(
            'تعذّر تحميل العروض',
            style: GoogleFonts.cairo(
              fontSize: 16.sp,
              fontWeight: FontWeight.bold,
              color: AppColors.neutral700,
            ),
          ),
          SizedBox(height: 16.h),
          ElevatedButton(
            onPressed: onRetry,
            style: ElevatedButton.styleFrom(
              backgroundColor: _kFireA,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r)),
              padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 12.h),
              elevation: 4,
              shadowColor: _kFireA.withValues(alpha: 0.4),
            ),
            child: Text('إعادة المحاولة',
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
