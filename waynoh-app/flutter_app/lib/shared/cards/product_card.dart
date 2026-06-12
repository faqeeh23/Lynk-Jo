import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/lynk_theme_tokens.dart';
import '../../core/models/product_model.dart';
import '../../core/providers/favorites_provider.dart';
import '../../core/services/custom_image_cache_manager.dart';
import '../../core/widgets/tap_target.dart';
import '../widgets/guest_prompt_widget.dart';
import '../../core/providers/auth_state_provider.dart';
import '../cards/store_card.dart';
import '../widgets/ux_enhancements.dart';

/// Grayscale matrix for out-of-stock product images (matches web filter).
const List<double> _kGrayscaleMatrix = <double>[
  0.2126, 0.7152, 0.0722, 0, 0,
  0.2126, 0.7152, 0.0722, 0, 0,
  0.2126, 0.7152, 0.0722, 0, 0,
  0, 0, 0, 1, 0,
];

Color _colorDotFromName(String raw) {
  const map = <String, Color>{
    'أسود': Color(0xFF000000),
    'أبيض': Color(0xFFFFFFFF),
    'أحمر': Color(0xFFE53935),
    'أزرق': Color(0xFF1E88E5),
    'أخضر': Color(0xFF43A047),
    'أصفر': Color(0xFFFDD835),
    'برتقالي': Color(0xFFFB8C00),
    'بنفسجي': Color(0xFF8E24AA),
    'وردي': Color(0xFFEC407A),
    'رمادي': Color(0xFF757575),
    'بني': Color(0xFF6D4C41),
    'بيج': Color(0xFFD7CCC8),
    'black': Color(0xFF000000),
    'white': Color(0xFFFFFFFF),
    'red': Color(0xFFE53935),
    'blue': Color(0xFF1E88E5),
    'green': Color(0xFF43A047),
    'yellow': Color(0xFFFDD835),
    'orange': Color(0xFFFB8C00),
    'purple': Color(0xFF8E24AA),
    'pink': Color(0xFFEC407A),
    'gray': Color(0xFF757575),
    'brown': Color(0xFF6D4C41),
    'beige': Color(0xFFD7CCC8),
  };
  final key = raw.trim().toLowerCase();
  return map[key] ?? const Color(0xFFDDDDDD);
}

int? _resolvedStock(Product p) {
  final parsed = int.tryParse(p.quantity ?? '');
  if (parsed != null) return parsed;
  if (p.variants != null && p.variants!.isNotEmpty) {
    return p.variants!.fold<int>(0, (a, v) => a + v.stock);
  }
  return null;
}

class ProductCard extends HookConsumerWidget {
  final Product product;
  final Store? store;
  final VoidCallback? onTap;
  final VoidCallback? onFavoriteToggle;
  final String? heroTagSuffix;

  const ProductCard({
    super.key,
    required this.product,
    this.store,
    this.onTap,
    this.onFavoriteToggle,
    this.heroTagSuffix,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFavorite = ref.watch(isFavoriteProvider(product.id));
    final favoritesNotifier = ref.read(favoritesProvider.notifier);

    final discountPct = product.discountPercent;
    final hasDiscount = discountPct != null && discountPct > 0;
    final stock = _resolvedStock(product);
    final isOutOfStock = stock != null && stock == 0;
    final lowStock = stock != null && stock > 0 && stock < 10;
    final lowStockVery = stock != null && stock > 0 && stock < 5;

    final storeLabel = store?.name ?? product.storeName ?? 'متجر';
    final verified = store?.isVerified == true;

    final radius = 14.r;
    final borderColor = const Color(0xFFF1F5F9);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(radius),
          splashColor: AppColors.primary100.withValues(alpha: 0.35),
          highlightColor: AppColors.primary100.withValues(alpha: 0.15),
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: borderColor, width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 62,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Hero(
                        tag:
                            'product_${product.id}_${heroTagSuffix ?? key?.hashCode ?? identityHashCode(this)}',
                        child: ClipRRect(
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(radius),
                          ),
                          child: ColoredBox(
                            color: const Color(0xFFF8FAFC),
                            child: isOutOfStock
                                ? ColorFiltered(
                                    colorFilter:
                                        const ColorFilter.matrix(_kGrayscaleMatrix),
                                    child: CachedNetworkImage(
                                      imageUrl: product.displayImage,
                                      cacheManager: CustomImageCacheManager(),
                                      fit: BoxFit.cover,
                                      placeholder: (context, url) =>
                                          const ShimmerImagePlaceholder(),
                                      errorWidget: (context, url, error) =>
                                          Icon(Icons.broken_image_outlined,
                                              color: Colors.grey.shade400),
                                    ),
                                  )
                                : CachedNetworkImage(
                                    imageUrl: product.displayImage,
                                    cacheManager: CustomImageCacheManager(),
                                    fit: BoxFit.cover,
                                    placeholder: (context, url) =>
                                        const ShimmerImagePlaceholder(),
                                    errorWidget: (context, url, error) => Icon(
                                        Icons.broken_image_outlined,
                                        color: Colors.grey.shade400),
                                  ),
                          ),
                        ),
                      ),
                      if (hasDiscount)
                        Positioned(
                          top: 10.h,
                          right: 10.w,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 10.w, vertical: 4.h),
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
                                  blurRadius: 12,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Text(
                              '-${discountPct.toStringAsFixed(0)}%',
                              style: GoogleFonts.cairo(
                                fontSize: 10.sp,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                        ),
                      if (lowStock)
                        Positioned(
                          top: hasDiscount ? 40.h : 10.h,
                          right: 10.w,
                          child: Container(
                            constraints: BoxConstraints(maxWidth: 160.w),
                            padding: EdgeInsets.symmetric(
                                horizontal: 9.w, vertical: 3.h),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.96),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: const Color(0xFFFFEDD5)),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFC2410C)
                                      .withValues(alpha: 0.12),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Text(
                              lowStockVery ? 'كمية محدودة جداً' : 'كمية محدودة',
                              style: GoogleFonts.cairo(
                                fontSize: 9.5.sp,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFFC2410C),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      Positioned(
                        top: 4.h,
                        left: 4.w,
                        child: TapTarget(
                          minSize: 48,
                          borderRadius: BorderRadius.circular(24.r),
                          onTap: () {
                            final authState = ref.read(authStateProvider);
                            if (authState.value == null) {
                              showGuestPrompt(context, feature: 'المفضلة');
                              return;
                            }
                            favoritesNotifier.toggleFavorite(product);
                            onFavoriteToggle?.call();
                          },
                          child: Container(
                            width: 34.w,
                            height: 34.w,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Theme.of(context)
                                  .colorScheme
                                  .surface
                                  .withValues(alpha: 0.96),
                              border: Border.all(
                                color: Theme.of(context)
                                    .colorScheme
                                    .surface
                                    .withValues(alpha: 0.7),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .shadow
                                      .withValues(alpha: 0.12),
                                  blurRadius: 10,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: HeroIcon(
                              HeroIcons.heart,
                              style: isFavorite
                                  ? HeroIconStyle.solid
                                  : HeroIconStyle.outline,
                              size: 16.sp,
                              color: isFavorite
                                  ? Theme.of(context)
                                      .extension<LynkTokens>()!
                                      .like
                                  : AppColors.textTertiary,
                            ),
                          ),
                        ),
                      ),
                      Builder(builder: (context) {
                        final badgeChildren = <Widget>[];
                        if (product.isNewArrival) {
                          badgeChildren.add(
                            _Badge(
                              label: 'جديد',
                              background: const Color(0xFFC9A84C)
                                  .withValues(alpha: 0.15),
                              borderColor: const Color(0xFFC9A84C)
                                  .withValues(alpha: 0.25),
                              textColor: AppColors.accentDark,
                            ),
                          );
                        }
                        final vol = product.perfumeVolume?.trim();
                        if (vol != null && vol.isNotEmpty) {
                          if (badgeChildren.isNotEmpty) {
                            badgeChildren.add(SizedBox(height: 4.h));
                          }
                          badgeChildren.add(
                            _Badge(
                              label: '$vol مل',
                              background: const Color(0xFFF1F5F9)
                                  .withValues(alpha: 0.92),
                              borderColor: Colors.transparent,
                              textColor: AppColors.primaryColor,
                            ),
                          );
                        }
                        if (badgeChildren.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        return Positioned(
                          top: 50.h,
                          left: 10.w,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: badgeChildren,
                          ),
                        );
                      }),
                      Positioned(
                        right: 8.w,
                        bottom: 8.h,
                        child: Container(
                          constraints: BoxConstraints(maxWidth: 170.w),
                          padding: EdgeInsets.symmetric(
                              horizontal: 10.w, vertical: 3.h),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.95),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: const Color(0xFFE4E4E7).withValues(alpha: 0.8),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.07),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  storeLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.cairo(
                                    fontSize: 10.sp,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.neutral600,
                                  ),
                                ),
                              ),
                              if (verified) ...[
                                SizedBox(width: 4.w),
                                Icon(
                                  Icons.verified_rounded,
                                  size: 13.sp,
                                  color: AppColors.primaryColor,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      if (isOutOfStock)
                        Positioned.fill(
                          child: ColoredBox(
                            color: Colors.white.withValues(alpha: 0.4),
                            child: Center(
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 16.w, vertical: 6.h),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF111827)
                                      .withValues(alpha: 0.82),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color:
                                        Colors.white.withValues(alpha: 0.12),
                                  ),
                                ),
                                child: Text(
                                  'نفدت الكمية',
                                  style: GoogleFonts.cairo(
                                    fontSize: 11.sp,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 38,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(8.w, 5.h, 8.w, 7.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final showSwatches = product.colors != null &&
                                  product.colors!.isNotEmpty &&
                                  constraints.maxHeight > 42;
                              return Align(
                                alignment: Alignment.topRight,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.topRight,
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      maxWidth: constraints.maxWidth,
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          product.name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.cairo(
                                            fontSize: 12.sp,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.neutral900,
                                            height: 1.25,
                                            letterSpacing: -0.2,
                                          ),
                                        ),
                                        if (showSwatches) ...[
                                          SizedBox(height: 4.h),
                                          Container(
                                            padding:
                                                EdgeInsets.only(top: 3.h),
                                            decoration: const BoxDecoration(
                                              border: Border(
                                                top: BorderSide(
                                                  color: Color(0xFFF1F5F9),
                                                  width: 1,
                                                ),
                                              ),
                                            ),
                                            child: Row(
                                              children: [
                                                for (final c in product
                                                    .colors!.take(4))
                                                  Padding(
                                                    padding: EdgeInsets.only(
                                                        left: 3.w),
                                                    child: _ColorDot(
                                                        colorName: c),
                                                  ),
                                                if (product.colors!.length > 4)
                                                  Container(
                                                    margin: EdgeInsets.only(
                                                        right: 2.w),
                                                    padding:
                                                        EdgeInsets.symmetric(
                                                            horizontal: 4.w,
                                                            vertical: 1.h),
                                                    decoration: BoxDecoration(
                                                      color: const Color(
                                                          0xFFF1F5F9),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              999),
                                                    ),
                                                    child: Text(
                                                      '+${product.colors!.length - 4}',
                                                      style: GoogleFonts.cairo(
                                                        fontSize: 8.sp,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: AppColors
                                                            .neutral500,
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.only(top: 4.h),
                          decoration: const BoxDecoration(
                            border: Border(
                              top: BorderSide(
                                color: Color(0xFFF1F5F9),
                                width: 1,
                              ),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: _PriceBlock(product: product),
                              ),
                              _ShareCircleButton(
                                onTap: () async {
                                  await SharePlus.instance.share(
                                    ShareParams(
                                      text:
                                          'شاهد هذا المنتج: ${product.name}\n${product.discountedPrice} د.ا',
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color background;
  final Color borderColor;
  final Color textColor;

  const _Badge({
    required this.label,
    required this.background,
    required this.borderColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(6.r),
        border: Border.all(color: borderColor),
      ),
      child: Text(
        label,
        style: GoogleFonts.cairo(
          fontSize: 8.5.sp,
          fontWeight: FontWeight.w800,
          color: textColor,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  final String colorName;

  const _ColorDot({required this.colorName});

  @override
  Widget build(BuildContext context) {
    final bg = _colorDotFromName(colorName);
    final lightBorder = bg == Colors.white ||
        colorName.trim().toLowerCase() == 'بيج' ||
        colorName.trim().toLowerCase() == 'beige' ||
        colorName.trim().toLowerCase() == 'أبيض' ||
        colorName.trim().toLowerCase() == 'white';
    return Container(
      width: 12.w,
      height: 12.w,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bg,
        border: Border.all(
          color: lightBorder ? const Color(0xFFCCCCCC) : Colors.white,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
    );
  }
}

class _PriceBlock extends StatelessWidget {
  final Product product;

  const _PriceBlock({required this.product});

  @override
  Widget build(BuildContext context) {
    final hasPrice = product.price > 0 && product.discountedPrice > 0;
    if (!hasPrice) {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
        decoration: BoxDecoration(
          color: const Color(0xFFC9A84C).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: const Color(0xFFC9A84C).withValues(alpha: 0.2),
          ),
        ),
        child: Text(
          'اسأل عن السعر',
          style: GoogleFonts.cairo(
            fontSize: 10.5.sp,
            fontWeight: FontWeight.w700,
            color: AppColors.accentDark,
            height: 1,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      );
    }
    final hasDisc = product.discountPercent != null && product.discountPercent! > 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${product.discountedPrice.toStringAsFixed(2)} د.ا',
          style: GoogleFonts.cairo(
            fontSize: 13.5.sp,
            fontWeight: FontWeight.w900,
            color: AppColors.primaryColor,
            height: 1,
            letterSpacing: -0.2,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        if (hasDisc) ...[
          SizedBox(height: 2.h),
          Text(
            product.price.toStringAsFixed(2),
            style: GoogleFonts.cairo(
              fontSize: 10.sp,
              fontWeight: FontWeight.w500,
              color: AppColors.neutral400,
              decoration: TextDecoration.lineThrough,
              decorationColor: AppColors.neutral400,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ],
    );
  }
}

class _ShareCircleButton extends StatelessWidget {
  final VoidCallback onTap;

  const _ShareCircleButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 32.w,
          height: 32.w,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFFF1F5F9),
            border: Border.all(color: const Color(0xFFE2E8F0), width: 1.5),
          ),
          child: HeroIcon(
            HeroIcons.share,
            style: HeroIconStyle.solid,
            size: 14.sp,
            color: AppColors.primaryColor,
          ),
        ),
      ),
    );
  }
}
