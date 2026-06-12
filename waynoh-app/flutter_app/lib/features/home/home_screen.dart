import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../layout/custom_drawer.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart' as hi;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../core/models/product_model.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/unread_notifications_provider.dart';
import '../../core/providers/cart_provider.dart';
import '../../core/providers/category_tree_provider.dart';
import '../../core/providers/home_provider.dart';
import '../../core/providers/pending_reviews_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/lynk_theme_tokens.dart';
import '../../core/utils/haptics.dart';
import '../../core/utils/home_category_filters.dart';
import '../../shared/cards/product_card.dart';
import '../../shared/cards/store_card.dart';
import '../../shared/widgets/section_header.dart';
import '../../shared/widgets/skeletons.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/banner_carousel.dart';
// Removed unused featured_stores_provider.dart import
import '../../core/providers/recently_viewed_provider.dart';
import '../../core/providers/nearby_stores_provider.dart';
import '../../core/services/custom_image_cache_manager.dart';
import '../reviews/review_widgets.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../core/widgets/tap_target.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final homeDataAsync = ref.watch(homeDataProvider);
    final authState = ref.watch(authProvider);
    final userName = authState.user?['name'] ?? 'مستخدم';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        endDrawer: const CustomDrawer(),
        body: Stack(
          children: [
            RefreshIndicator(
              onRefresh: () async => ref.refresh(homeDataProvider.future),
              color: AppColors.primaryColor,
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics()),
                slivers: [
                  // 1. ═══ DYNAMIC APP BAR ═══
                  _buildAppBar(context, userName),

                  // 2. ═══ DYNAMIC SEARCH BAR ═══
                  SliverToBoxAdapter(
                    child: _buildSearchBar(context),
                  ),

                  // The rest of the page relies on AsyncValue from homeDataAsync
                  // ═══ DYNAMIC CONTENT (TabBar, Banners, Announcements, Promos, Grid) ═══
                  ...homeDataAsync.when(
                    loading: () => [const _LoadingContent()],
                    error: (err, stack) => [
                      SliverFillRemaining(
                        child: _ErrorContent(
                            onRetry: () => ref.refresh(homeDataProvider)),
                      ),
                    ],
                    data: (data) => _buildSheinLayout(context, ref, data),
                  ),
                ],
              ),
            ),
            // Auto-review prompt
            const _PendingReviewChecker(),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildSheinLayout(BuildContext context, WidgetRef ref, HomeData data) {
    return [
      // 3. ═══ DYNAMIC TOP CATEGORIES TABBAR ═══
      SliverPersistentHeader(
        pinned: true,
        floating: true,
        delegate: _CategoriesHeaderDelegate(),
      ),

      // 4. ═══ DYNAMIC HERO BANNER CAROUSEL ═══
      // The current banners provider uses a separate call, so we inject the existing BannerCarousel
      // which handles its own state, or pass it via data if we added banners to HomeData.
      // But we have BannerCarousel widget already which watches its own provider.
      SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.only(top: 8.h),
          child: const BannerCarousel(), 
        ),
      ),

      // 5. ═══ DYNAMIC INFO BAR ═══
      if (data.announcements.isNotEmpty)
        SliverToBoxAdapter(
          child: _DynamicInfoBar(announcements: data.announcements),
        ),

      // 6. ═══ DYNAMIC COUPONS / PROMO SECTION ═══
      if (data.campaigns.isNotEmpty)
        SliverToBoxAdapter(
          child: _DynamicCouponsSection(campaigns: data.campaigns),
        ),

      // 7. ═══ DYNAMIC CIRCULAR CATEGORIES GRID ═══
      SliverToBoxAdapter(
        child: Consumer(
          builder: (context, ref, _) {
            final selectedId = ref.watch(selectedMainCategoryProvider);
            final mainCatsAsync = ref.watch(mainCategoriesProvider);

              if (selectedId == null) {
              // "الكل" selected: show main categories
              if (data.categories.isNotEmpty) {
                return _DynamicCircularCategoriesGrid(
                  categories: withHomePerfumeCategoryIfMissing(
                    data.categories
                        .where((c) => !shouldHideHomeCategoryUi(c.nameAr))
                        .toList(),
                  ),
                );
              }
              // Fallback: use mainCategoriesProvider
              return mainCatsAsync.when(
                data: (mainCats) {
                  if (mainCats.isEmpty) return const SizedBox();
                  return _DynamicCircularCategoriesGrid(
                    categories: withHomePerfumeCategoryIfMissing(mainCats),
                  );
                },
                loading: () => SizedBox(height: 100.h, child: const Center(child: CircularProgressIndicator())),
                error: (_, __) => const SizedBox(),
              );
            }

            final subCategoriesAsync = ref.watch(subCategoriesProvider(selectedId));
            return mainCatsAsync.when(
              data: (mainCats) {
                const audienceMap = <String, String>{
                  'نسائي': 'women',
                  'رجالي': 'men',
                  'أطفال': 'kids',
                  'اطفال': 'kids',
                  'العطور': 'unisex',
                  'عطور': 'unisex',
                };
                String? audience;
                try {
                  final selectedCat = mainCats.firstWhere((c) => c.id == selectedId);
                  final name = selectedCat.nameAr;
                  audience = audienceMap[name] ??
                      audienceMap[homeMainCategoryKey(name)];
                } catch (_) {}

                return subCategoriesAsync.when(
                  data: (subCategories) {
                    if (subCategories.isEmpty) return const SizedBox();
                    return _DynamicCircularCategoriesGrid(
                      categories: subCategories,
                      parentAudience: audience,
                    );
                  },
                  loading: () => SizedBox(height: 100.h, child: const Center(child: CircularProgressIndicator())),
                  error: (_, __) => const SizedBox(),
                );
              },
              loading: () => SizedBox(height: 100.h, child: const Center(child: CircularProgressIndicator())),
              error: (_, __) => const SizedBox(),
            );
          },
        ),
      ),

      // 8. ═══ RECOMMENDED / TRENDING / NEARBY STORES ═══
      SliverToBoxAdapter(child: SizedBox(height: 24.h)),
      if (data.stores.isNotEmpty)
        SliverToBoxAdapter(
          child: _RecommendedStoresSection(stores: data.stores),
        ),
      SliverToBoxAdapter(child: SizedBox(height: 24.h)),
      const SliverToBoxAdapter(
        child: _RecentlyViewedSection(),
      ),
      SliverToBoxAdapter(child: SizedBox(height: 24.h)),
      const SliverToBoxAdapter(
        child: _NearbyStoresSection(),
      ),

      // Then standard products like New Arrivals and Flash Sales
      SliverToBoxAdapter(child: SizedBox(height: 24.h)),
      if (data.flashSales.isNotEmpty) ...[
        SliverToBoxAdapter(
          child: SectionHeader(
            title: 'تخفيضات خاطفة ⚡',
            icon: hi.HeroIcons.bolt,
            iconColor: const Color(0xFFE8453C),
            iconBackground: const Color(0xFFFEE2E2),
          ),
        ),
        SliverToBoxAdapter(child: SizedBox(height: 16.h)),
        SliverToBoxAdapter(
          child: _LinkProductList(
              products: data.flashSales,
              storesMap: data.storesMap,
              sectionKey: 'flash'),
        ),
        SliverToBoxAdapter(child: SizedBox(height: 32.h)),
      ],

      // Trending Products
      if (data.popularProducts.isNotEmpty) ...[
        SliverToBoxAdapter(
          child: SectionHeader(
            title: 'الأكثر رواجاً',
            icon: hi.HeroIcons.fire,
          ),
        ),
        SliverToBoxAdapter(child: SizedBox(height: 20.h)),
        SliverToBoxAdapter(
          child: _LinkProductList(
              products: data.popularProducts,
              storesMap: data.storesMap,
              sectionKey: 'popular'),
        ),
        SliverToBoxAdapter(child: SizedBox(height: 32.h)),
      ],

      // Trending Stores
      if (data.stores.isNotEmpty) ...[
        SliverToBoxAdapter(
          child: SectionHeader(
            title: 'متاجر رائجة',
            icon: hi.HeroIcons.fire,
            onViewAll: () => context.push('/stores'),
          ),
        ),
        SliverToBoxAdapter(child: SizedBox(height: 20.h)),
        SliverToBoxAdapter(
          child: _TrendingStoresList(stores: data.stores),
        ),
        SliverToBoxAdapter(child: SizedBox(height: 32.h)),
      ],

      // New Arrivals
      SliverToBoxAdapter(
        child: SectionHeader(
          title: 'وصل حديثاً ✨',
          icon: hi.HeroIcons.sparkles,
          onViewAll: () => context.push('/search?sort=newest'),
        ),
      ),
      SliverToBoxAdapter(child: SizedBox(height: 20.h)),
      SliverToBoxAdapter(
        child: _LinkProductList(
            products: data.latestProducts,
            storesMap: data.storesMap,
            sectionKey: 'new'),
      ),
      SliverToBoxAdapter(child: SizedBox(height: 100.h)), // bottom padding
    ];
  }

  // ═══════════════════════════════════════════════════════════════
  // SEARCH BAR WIDGET
  // ═══════════════════════════════════════════════════════════════

  Widget _buildSearchBar(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 12.h),
      child: GestureDetector(
        onTap: () {
          AppHaptics.lightImpact();
          context.push('/search');
        },
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
          decoration: BoxDecoration(
            color: AppColors.neutral50,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(color: AppColors.neutral200, width: 1),
          ),
          child: Row(
            children: [
              hi.HeroIcon(hi.HeroIcons.magnifyingGlass,
                  color: AppColors.neutral500, size: 20),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  'ابحث عن منتجات، علامات تجارية...',
                  style: GoogleFonts.cairo(
                    fontSize: 13.sp,
                    color: AppColors.neutral400,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.all(6.w),
                decoration: BoxDecoration(
                  color: AppColors.accentColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: hi.HeroIcon(hi.HeroIcons.camera,
                    color: AppColors.accentColor, size: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // HEADER / APP BAR
  // ═══════════════════════════════════════════════════════════════

  Widget _buildAppBar(BuildContext context, String userName) {
    return SliverAppBar(
      floating: true,
      pinned: false,
      elevation: 0,
      backgroundColor: Theme.of(context).colorScheme.surface,
      surfaceTintColor: Colors.transparent,
      titleSpacing: 0,
      centerTitle: false,
      toolbarHeight: 68,
      leading: Padding(
        padding: EdgeInsets.only(right: 16.w),
        child: _HeaderActionIcon(
          icon: hi.HeroIcons.bars3BottomRight,
          onTap: () => Scaffold.of(context).openEndDrawer(),
        ),
      ),
      leadingWidth: 68,
      title: Row(
        children: [
          // Logo: bounded width + contain — avoids both trailing empty space (wide box)
          // and Row overflow (unbounded width from fitHeight alone).
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: 36.h, maxWidth: 96.w),
            child: Image.asset(
              'assets/images/Horizontal_logo.png',
              fit: BoxFit.contain,
              alignment: Alignment.centerLeft,
            ),
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'مرحباً، $userName 👋',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.neutral500,
                        fontWeight: FontWeight.w500,
                      ),
                ),
                Text(
                  'اكتشف الأناقة',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.primaryColor,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        // Cart Icon
        Consumer(
          builder: (context, ref, _) {
            final cartState = ref.watch(cartProvider);
            final totalItems = cartState.totalItemCount;
            return Padding(
              padding: EdgeInsets.only(left: 8.w),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  _HeaderActionIcon(
                    icon: hi.HeroIcons.shoppingCart,
                    onTap: () => context.push('/cart'),
                  ),
                  if (totalItems > 0)
                    Positioned(
                      right: 4.w,
                      top: 4.h,
                      child: Container(
                        padding: EdgeInsets.all(4.w),
                        constraints:
                            BoxConstraints(minWidth: 18.w, minHeight: 18.h),
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .extension<LynkTokens>()!
                              .badgeUrgent,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            totalItems > 9 ? '9+' : '$totalItems',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  fontSize: 9.sp,
                                  fontWeight: FontWeight.w900,
                                  color: Theme.of(context)
                                      .extension<LynkTokens>()!
                                      .badgeUrgentForeground,
                                  height: 1,
                                ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
        // Notifications Icon
        Padding(
          padding: EdgeInsets.only(left: 16.w),
          child: Consumer(
            builder: (context, ref, _) {
              final unreadCount =
                  ref.watch(unreadNotificationsCountProvider).value ?? 0;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  _HeaderActionIcon(
                    icon: hi.HeroIcons.bell,
                    onTap: () => context.push('/notifications'),
                  ),
                  if (unreadCount > 0)
                    Positioned(
                      top: -4,
                      right: -4,
                      child: Container(
                        padding: EdgeInsets.all(4.w),
                        constraints:
                            BoxConstraints(minWidth: 18.w, minHeight: 18.h),
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .extension<LynkTokens>()!
                              .badgeUrgent,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            unreadCount > 99 ? '99+' : '$unreadCount',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  fontSize: 9.sp,
                                  fontWeight: FontWeight.w900,
                                  color: Theme.of(context)
                                      .extension<LynkTokens>()!
                                      .badgeUrgentForeground,
                                  height: 1,
                                ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// HEADER ACTION ICON
// ═══════════════════════════════════════════════════════════════

class _HeaderActionIcon extends StatelessWidget {
  final hi.HeroIcons icon;
  final VoidCallback onTap;

  const _HeaderActionIcon({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return TapTarget(
      minSize: 48,
      borderRadius: BorderRadius.circular(24),
      onTap: () {
        AppHaptics.lightImpact();
        onTap();
      },
      child: Container(
        padding: EdgeInsets.all(10.w),
        decoration: BoxDecoration(
          color: AppColors.neutral50,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.neutral100, width: 1),
        ),
        child: hi.HeroIcon(icon, size: 22, color: AppColors.neutral800),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// SHEIN-STYLE DYNAMIC HEADER COMPONENTS
// ═══════════════════════════════════════════════════════════════

class _CategoriesHeaderDelegate extends SliverPersistentHeaderDelegate {
  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Consumer(
      builder: (context, ref, _) {
        final mainCategoriesAsync = ref.watch(mainCategoriesProvider);
        final selectedId = ref.watch(selectedMainCategoryProvider);

        return Container(
          height: maxExtent,
          color: Colors.white,
          child: mainCategoriesAsync.when(
            data: (categories) {
              return ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                itemCount: categories.length + 1,
                separatorBuilder: (_, __) => SizedBox(width: 8.w),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    final isSelected = selectedId == null;
                    return GestureDetector(
                      onTap: () {
                        AppHaptics.lightImpact();
                        ref.read(selectedMainCategoryProvider.notifier).select(null);
                      },
                      child: Container(
                        alignment: Alignment.center,
                        padding: EdgeInsets.symmetric(horizontal: 16.w),
                        decoration: BoxDecoration(
                          color: isSelected ? AppColors.primaryColor : AppColors.neutral50,
                          borderRadius: BorderRadius.circular(20.r),
                        ),
                        child: Text(
                          'الكل',
                          style: GoogleFonts.cairo(
                            fontSize: 13.sp,
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                            color: isSelected ? Colors.white : AppColors.neutral700,
                          ),
                        ),
                      ),
                    );
                  }

                  final cat = categories[index - 1];
                  final isSelected = cat.id == selectedId;
                  return GestureDetector(
                    onTap: () {
                      AppHaptics.lightImpact();
                      ref.read(selectedMainCategoryProvider.notifier).select(cat.id);
                    },
                    child: Container(
                      alignment: Alignment.center,
                      padding: EdgeInsets.symmetric(horizontal: 16.w),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.primaryColor : AppColors.neutral50,
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      child: Text(
                        cat.nameAr,
                        style: GoogleFonts.cairo(
                          fontSize: 13.sp,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                          color: isSelected ? Colors.white : AppColors.neutral700,
                        ),
                      ),
                    ),
                  );
                },
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => const SizedBox(),
          ),
        );
      },
    );
  }

  @override
  double get maxExtent => 50.h;
  @override
  double get minExtent => 50.h;
  @override
  bool shouldRebuild(covariant _CategoriesHeaderDelegate oldDelegate) => true;
}

class _DynamicInfoBar extends StatelessWidget {
  final List<dynamic> announcements;
  const _DynamicInfoBar({required this.announcements});

  @override
  Widget build(BuildContext context) {
    // Only display first active announcement for now, can be an auto-scrolling ticker
    final announcement = announcements.first;
    return Container(
      width: double.infinity,
      color: AppColors.neutral50,
      padding: EdgeInsets.symmetric(vertical: 8.h, horizontal: 16.w),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          hi.HeroIcon(hi.HeroIcons.megaphone, size: 16, color: AppColors.primaryColor),
          SizedBox(width: 8.w),
          Flexible(
            child: Text(
              announcement.textAr,
              style: GoogleFonts.cairo(
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryColor,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (announcement.linkUrl != null) ...[
            SizedBox(width: 4.w),
            hi.HeroIcon(hi.HeroIcons.chevronLeft, size: 14, color: AppColors.primaryColor),
          ]
        ],
      ),
    );
  }
}

class _DynamicCouponsSection extends StatelessWidget {
  final List<dynamic> campaigns;
  const _DynamicCouponsSection({required this.campaigns});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 12.h),
      child: SizedBox(
        height: 100.h,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          itemCount: campaigns.length,
          separatorBuilder: (_, __) => SizedBox(width: 12.w),
          itemBuilder: (context, index) {
            final campaign = campaigns[index];
            return Container(
              width: 280.w,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF0EC), // Light Coral
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: const Color(0xFFFCD3CE), width: 1),
              ),
              child: Row(
                children: [
                  Container(
                    width: 80.w,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8453C),
                      borderRadius: BorderRadius.only(
                        topRight: Radius.circular(12.r),
                        bottomRight: Radius.circular(12.r),
                      ),
                    ),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            campaign.discountType == 'percentage'
                                ? '%${campaign.discountValue?.toInt()}'
                                : '${campaign.discountValue?.toInt()}',
                            style: GoogleFonts.poppins(
                              fontSize: 20.sp,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              height: 1.1,
                            ),
                          ),
                          Text(
                            'خصم',
                            style: GoogleFonts.cairo(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            campaign.titleAr ?? '',
                            style: GoogleFonts.cairo(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w800,
                              color: AppColors.neutral900,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: 2.h),
                          Text(
                            campaign.code != null ? 'استخدم الكود: ${campaign.code}' : 'عرض خاص',
                            style: GoogleFonts.cairo(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFFE8453C),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DynamicCircularCategoriesGrid extends StatelessWidget {
  final List<dynamic> categories;
  final String? parentAudience;

  const _DynamicCircularCategoriesGrid({
    required this.categories,
    this.parentAudience,
  });

  /// Main category images: keep existing assets where unique,
  /// and override only the categories that were duplicating/missing.
  static final Map<String, String> _mainImageMap = {
    'نسائي': 'assets/images/categories/woman.jpg',
    'رجالي': 'assets/images/categories/man.jpg',
    'أطفال': kHomeKidsCategoryImageUrl,
    'العطور': kHomePerfumeCategoryImageUrl,
  };

  static const _womenImageMap = <String, String>{
    'فستان': 'assets/images/categories/women/فستان.jpg',
    'تيشيرت': 'assets/images/categories/women/تيشيرت نسائي.jpg',
    'بنطلون': 'assets/images/categories/women/بنطال نسائي.jpg',
    'هودي': 'assets/images/categories/women/هودي نسائي.jpg',
    'جاكيت': 'assets/images/categories/women/جاكيت نسائي.jpg',
    'قميص': 'assets/images/categories/women/قميص نسائي.jpg',
    'معطف': 'assets/images/categories/women/معطف نسائي.jpg',
    'سويتر': 'assets/images/categories/women/سويتر نسائي.jpg',
    'حقيبة': 'assets/images/categories/women/حقيبه نسائيه.jpg',
    'حذاء كلاسيكي': 'assets/images/categories/women/حذاء كلاسيكي نسائي.jpg',
    'حذاء عالي': 'assets/images/categories/women/حذاء عالي نسائي.jpg',
    'ساعة': 'assets/images/categories/women/ساعة نسائيه.jpg',
    'نظارة': 'assets/images/categories/women/نظاره شمسية نسائيه.jpg',
    'خاتم': 'assets/images/categories/women/خاتم نسائي.jpg',
  };

  static const _menImageMap = <String, String>{
    'تيشيرت': 'assets/images/categories/men/تيشيرت.jpg',
    'بنطلون': 'assets/images/categories/men/بنطلون.jpg',
    'هودي': 'assets/images/categories/men/هودي.jpg',
    'جاكيت': 'assets/images/categories/men/جاكيت.jpg',
    'قميص': 'assets/images/categories/men/قميص.jpg',
    'شورت': 'assets/images/categories/men/شورت.jpg',
    'معطف': 'assets/images/categories/men/معطف.jpg',
    'سويتر': 'assets/images/categories/men/سويتر.jpg',
    'حذاء رياضي': 'assets/images/categories/men/حذاء رياضي.jpg',
    'حذاء كلاسيكي': 'assets/images/categories/men/حذاء كلاسيكي.jpg',
    'شبشب': 'assets/images/categories/men/شبشب.jpg',
    'ساعة': 'assets/images/categories/men/ساعه.jpg',
    'نظارة': 'assets/images/categories/men/نضاره.jpg',
    'حزام': 'assets/images/categories/men/حزام.jpg',
  };

  static bool _isKidsMainCategory(String nameAr) {
    return homeMainCategoryKey(nameAr) == 'أطفال';
  }

  String? _getLocalImage(String nameAr) {
    final mainKey = homeMainCategoryKey(nameAr);
    if (_mainImageMap.containsKey(mainKey)) return _mainImageMap[mainKey];
    if (parentAudience == 'men') return _menImageMap[nameAr];
    if (parentAudience == 'women') return _womenImageMap[nameAr];
    return null;
  }

  Widget _categoryCircleChild(BuildContext context, dynamic cat, String? localImage) {
    Widget fallbackIcon() {
      if (_isKidsMainCategory(cat.nameAr?.toString() ?? '')) {
        return Icon(
          Icons.child_care_rounded,
          color: AppColors.neutral400,
          size: 28.sp,
        );
      }
      return Icon(Icons.category, color: AppColors.neutral400);
    }

    if (cat.iconUrl != null && cat.iconUrl!.isNotEmpty) {
      if (cat.iconUrl!.startsWith('http')) {
        return CachedNetworkImage(
          imageUrl: cat.iconUrl!,
          fit: BoxFit.cover,
          placeholder: (context, url) =>
              const Center(child: CircularProgressIndicator(strokeWidth: 2)),
          errorWidget: (context, url, error) => fallbackIcon(),
        );
      }
      return Image.asset(
        cat.iconUrl!,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => fallbackIcon(),
      );
    }
    if (localImage != null) {
      if (localImage.startsWith('http://') || localImage.startsWith('https://')) {
        return CachedNetworkImage(
          imageUrl: localImage,
          fit: BoxFit.cover,
          memCacheWidth: 200,
          placeholder: (context, url) => const Center(
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          errorWidget: (context, url, error) => fallbackIcon(),
        );
      }
      return Image.asset(
        localImage,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => fallbackIcon(),
      );
    }
    return fallbackIcon();
  }

  @override
  Widget build(BuildContext context) {
    // Take up to 10 items for the grid
    final gridItems = categories
        .where((c) =>
            !shouldHideHomeCategoryUi((c as dynamic).nameAr?.toString() ?? ''))
        .take(10)
        .toList();
    
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 16.h, horizontal: 16.w),
      child: Wrap(
        spacing: 16.w,
        runSpacing: 16.h,
        alignment: WrapAlignment.start,
        children: gridItems.map((cat) {
          final localImage = _getLocalImage(cat.nameAr);
          return GestureDetector(
            onTap: () {
                const audienceMap = <String, String>{
                  'نسائي': 'women',
                  'رجالي': 'men',
                  'أطفال': 'kids',
                  'اطفال': 'kids',
                  'العطور': 'unisex',
                  'عطور': 'unisex',
                };
                final audience = audienceMap[cat.nameAr] ??
                    audienceMap[homeMainCategoryKey(cat.nameAr)];
                if (parentAudience != null && parentAudience!.isNotEmpty) {
                  context.pushNamed(
                    'category',
                    pathParameters: {'name': cat.nameAr},
                    queryParameters: {'audience': parentAudience!},
                  );
                } else if (audience != null) {
                  context.pushNamed(
                    'category',
                    pathParameters: {'name': cat.nameAr},
                    queryParameters: {'audience': audience},
                  );
                } else {
                  context.pushNamed('category', pathParameters: {'name': cat.nameAr});
                }
              },
            child: SizedBox(
              width: (MediaQuery.of(context).size.width - 32.w - (4 * 16.w)) / 5,
              child: Column(
                children: [
                  Container(
                    width: 56.w,
                    height: 56.w,
                    decoration: BoxDecoration(
                      color: AppColors.neutral100,
                      shape: BoxShape.circle,
                    ),
                    clipBehavior: Clip.hardEdge,
                    child: _categoryCircleChild(context, cat, localImage),
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    cat.nameAr,
                    style: GoogleFonts.cairo(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.neutral800,
                      height: 1.2,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// RECOMMENDED STORES SECTION (Horizontal Scroll)
// ═══════════════════════════════════════════════════════════════

class _RecommendedStoresSection extends StatelessWidget {
  final List<Store> stores;
  const _RecommendedStoresSection({required this.stores});

  @override
  Widget build(BuildContext context) {
    if (stores.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'متاجر نوصي بها',
                style: GoogleFonts.cairo(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w800,
                  color: AppColors.neutral800,
                ),
              ),
              GestureDetector(
                onTap: () => context.push('/stores'),
                child: Text(
                  'عرض الكل',
                  style: GoogleFonts.cairo(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryColor,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 16.h),
        SizedBox(
          height: 110,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: 20.w),
            itemCount: stores.length,
            separatorBuilder: (_, __) => SizedBox(width: 16.w),
            itemBuilder: (context, index) {
              final store = stores[index];
              return _RecommendedStoreItem(store: store);
            },
          ),
        ),
      ],
    );
  }
}

class _RecommendedStoreItem extends StatelessWidget {
  final Store store;
  const _RecommendedStoreItem({required this.store});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        AppHaptics.lightImpact();
        context.push('/store/${store.id}');
      },
      child: SizedBox(
        width: 80,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Circular logo with thin border and shadow
            Container(
              width: 64,
              height: 64,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.neutral200.withValues(alpha: 0.5),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipOval(
                child: Container(
                  color: Colors.white,
                  child: store.logoUrl != null && store.logoUrl!.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: store.logoUrl!,
                          cacheManager: CustomImageCacheManager(),
                          fit: BoxFit.cover,
                          placeholder: (_, __) =>
                              Container(color: AppColors.neutral100),
                          errorWidget: (_, __, ___) =>
                              _StoreFallbackIcon(name: store.name),
                        )
                      : _StoreFallbackIcon(name: store.name),
                ),
              ),
            ),
            SizedBox(height: 8.h), // Increased slightly for spacing
            // Store name
            Text(
              store.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                fontSize: 11.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.neutral800,
              ),
            ),
            // Subdued minimal rating
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.star_rounded, size: 14, color: AppColors.goldAccent),
                SizedBox(width: 2.w),
                Text(
                  store.rating == 0 ? 'جديد' : store.rating.toStringAsFixed(1),
                  style: GoogleFonts.cairo(
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.neutral600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StoreFallbackIcon extends StatelessWidget {
  final String name;
  const _StoreFallbackIcon({required this.name});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primary50,
      child: Center(
        child: Text(
          name.isNotEmpty ? name[0] : 'م',
          style: GoogleFonts.cairo(
            fontSize: 22.sp,
            fontWeight: FontWeight.w900,
            color: AppColors.primaryColor,
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// LINK PRODUCT LIST (Horizontal) — Cards with store logo inside
// ═══════════════════════════════════════════════════════════════

class _LinkProductList extends StatelessWidget {
  final List<Product> products;
  final Map<String, Store> storesMap;
  final String sectionKey;

  const _LinkProductList(
      {required this.products,
      required this.storesMap,
      this.sectionKey = 'home'});

  @override
  Widget build(BuildContext context) {
    final listHeight =
        (MediaQuery.of(context).size.height * 0.42).clamp(280.0, 320.0);
    return SizedBox(
      height: listHeight,
      child: ListView.separated(
        padding: EdgeInsets.symmetric(horizontal: 20.w),
        scrollDirection: Axis.horizontal,
        itemCount: products.length,
        separatorBuilder: (_, __) => SizedBox(width: 16.w),
        itemBuilder: (context, index) {
          final product = products[index];
          final store = storesMap[product.shopId];
          return SizedBox(
            width: 170,
            child: ProductCard(
              product: product,
              store: store,
              heroTagSuffix: '${sectionKey}_$index',
              onTap: () => context.push('/product/${product.id}'),
            ),
          );
        },
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// TRENDING STORES LIST
// ═══════════════════════════════════════════════════════════════

class _TrendingStoresList extends StatelessWidget {
  final List<Store> stores;
  const _TrendingStoresList({required this.stores});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 180,
      child: ListView.separated(
        padding: EdgeInsets.symmetric(horizontal: 20.w),
        scrollDirection: Axis.horizontal,
        itemCount: stores.length,
        separatorBuilder: (_, __) => SizedBox(width: 12.w),
        itemBuilder: (context, index) {
          final store = stores[index];
          final cardWidth =
              (MediaQuery.of(context).size.width * 0.33).clamp(120.0, 150.0);
          return Container(
            width: cardWidth,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20.r),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => context.push('/store/${store.id}'),
                borderRadius: BorderRadius.circular(20.r),
                child: Padding(
                  padding: EdgeInsets.all(16.w),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border:
                              Border.all(color: AppColors.neutral100, width: 2),
                          image: DecorationImage(
                            image: NetworkImage(store.logoUrl ??
                                'https://placehold.co/100x100/png'),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      SizedBox(height: 12.h),
                      Text(
                        store.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.cairo(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w700,
                          color: AppColors.neutral900,
                          height: 1.3,
                        ),
                      ),
                      Text(
                        "متجر موثق",
                        style: GoogleFonts.cairo(
                          fontSize: 11.sp,
                          color: AppColors.primaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// LOADING & ERROR
// ═══════════════════════════════════════════════════════════════

class _LoadingContent extends StatelessWidget {
  const _LoadingContent();

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Column(
        children: [
          const CategorySkeleton(),
          SizedBox(height: 24.h),
          const StoresSkeleton(),
          SizedBox(height: 24.h),
          const ProductsGridSkeleton(),
        ],
      ),
    );
  }
}

class _ErrorContent extends StatelessWidget {
  final VoidCallback onRetry;
  const _ErrorContent({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return EmptyStateWidget(
      title: 'حدث خطأ في التحميل',
      subtitle: 'حاول مجدداً لاحقاً',
      icon: hi.HeroIcons.exclamationTriangle,
      onAction: onRetry,
      actionText: 'إعادة المحاولة',
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// FEATURED STORES SECTION
// ═══════════════════════════════════════════════════════════════

/* // Removed Featured Stores Feature
class _FeaturedStoresSection extends ConsumerWidget {
  const _FeaturedStoresSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final featuredAsync = ref.watch(featuredStoresProvider);
    final homeAsync = ref.watch(homeDataProvider);
    final fallbackStores = homeAsync.value?.stores ?? [];

    return featuredAsync.when(
      loading: () => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'متاجر مميزة',
            icon: hi.HeroIcons.star,
            onViewAll: () => context.push('/stores'),
          ),
          SizedBox(height: 20.h),
          const _FeaturedStoresShimmer(),
        ],
      ),
      error: (_, __) {
        if (fallbackStores.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: 'متاجر مميزة',
              icon: hi.HeroIcons.star,
              onViewAll: () => context.push('/stores'),
            ),
            SizedBox(height: 20.h),
            _FeaturedStoresListContent(stores: fallbackStores),
          ],
        );
      },
      data: (stores) {
        final displayStores = stores.isNotEmpty ? stores : fallbackStores;
        if (displayStores.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: 'متاجر مميزة',
              icon: hi.HeroIcons.star,
              onViewAll: () => context.push('/stores'),
            ),
            SizedBox(height: 20.h),
            _FeaturedStoresListContent(stores: displayStores),
          ],
        );
      },
    );
  }
}

class _FeaturedStoresListContent extends StatelessWidget {
  final List<Store> stores;
  const _FeaturedStoresListContent({required this.stores});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 155,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 20.w),
        itemCount: stores.length,
        separatorBuilder: (_, __) => SizedBox(width: 16.w),
        itemBuilder: (context, index) {
          return _FeaturedStoreCard(store: stores[index]);
        },
      ),
    );
  }
}

class _FeaturedStoreCard extends StatelessWidget {
  final Store store;
  const _FeaturedStoreCard({required this.store});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        AppHaptics.lightImpact();
        context.push('/store/${store.id}');
      },
      child: SizedBox(
        width: 100,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Circular logo with premium gradient border
            Container(
              width: 80,
              height: 80,
              padding: EdgeInsets.all(2.5.w),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [
                    AppColors.goldAccent,
                    AppColors.primaryColor,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.goldAccent.withValues(alpha: 0.25),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: ClipOval(
                  child: store.logoUrl != null && store.logoUrl!.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: store.logoUrl!,
                          cacheManager: CustomImageCacheManager(),
                          fit: BoxFit.cover,
                          placeholder: (_, __) =>
                              Container(color: AppColors.neutral100),
                          errorWidget: (_, __, ___) =>
                              _StoreFallbackIcon(name: store.name),
                        )
                      : _StoreFallbackIcon(name: store.name),
                ),
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              store.name,
              style: GoogleFonts.cairo(
                fontSize: 12.sp,
                fontWeight: FontWeight.bold,
                color: AppColors.neutral800,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: 2.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.star_rounded,
                    size: 13, color: Color(0xFFFFB800)),
                SizedBox(width: 3.w),
                Text(
                  store.rating == 0 ? 'جديد' : store.rating.toStringAsFixed(1),
                  style: GoogleFonts.cairo(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.neutral600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// FEATURED STORES SHIMMER
// ═══════════════════════════════════════════════════════════════

class _FeaturedStoresShimmer extends StatelessWidget {
  const _FeaturedStoresShimmer();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 140,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 20.w),
        itemCount: 5,
        separatorBuilder: (_, __) => SizedBox(width: 16.w),
        itemBuilder: (_, __) => SizedBox(
          width: 100,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Shimmer.fromColors(
                baseColor: AppColors.neutral200,
                highlightColor: AppColors.neutral100,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                  ),
                ),
              ),
              SizedBox(height: 8.h),
              Shimmer.fromColors(
                baseColor: AppColors.neutral200,
                highlightColor: AppColors.neutral100,
                child: Container(
                  width: 70,
                  height: 12,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6.r),
                  ),
                ),
              ),
              SizedBox(height: 6.h),
              Shimmer.fromColors(
                baseColor: AppColors.neutral200,
                highlightColor: AppColors.neutral100,
                child: Container(
                  width: 50,
                  height: 10,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6.r),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
*/

// ═══════════════════════════════════════════════════════════════
// PENDING REVIEW CHECKER
// ═══════════════════════════════════════════════════════════════

class _PendingReviewChecker extends ConsumerStatefulWidget {
  const _PendingReviewChecker();

  @override
  ConsumerState<_PendingReviewChecker> createState() =>
      _PendingReviewCheckerState();
}

class _PendingReviewCheckerState extends ConsumerState<_PendingReviewChecker> {
  bool _hasShown = false;

  @override
  Widget build(BuildContext context) {
    if (_hasShown) return const SizedBox.shrink();

    final pendingAsync = ref.watch(pendingReviewsProvider);

    pendingAsync.whenData((pending) {
      if (pending.isNotEmpty && !_hasShown) {
        _hasShown = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          final item = pending.first;
          showDialog(
            context: context,
            builder: (_) => Directionality(
              textDirection: TextDirection.rtl,
              child: SubmitReviewDialog(
                orderId: item['order_id'] ?? '',
                productId: item['product_id'] ?? '',
                storeId: item['store_id'] ?? '',
                productName: item['product_name'] ?? 'منتج',
              ),
            ),
          );
        });
      }
    });

    return const SizedBox.shrink();
  }
}

// ═══════════════════════════════════════════════════════════════
// RECENTLY VIEWED SECTION
// ═══════════════════════════════════════════════════════════════

class _RecentlyViewedSection extends ConsumerWidget {
  const _RecentlyViewedSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(recentlyViewedProvider);
    if (products.isEmpty) return const SizedBox.shrink();

    final homeAsync = ref.watch(homeDataProvider);
    final storesMap = homeAsync.value?.storesMap ?? {};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(
          title: 'شاهدته مؤخراً',
          icon: hi.HeroIcons.eye,
          onViewAll: null,
        ),
        SizedBox(height: 16.h),
        SizedBox(
          height:
              (MediaQuery.of(context).size.height * 0.42).clamp(280.0, 320.0),
          child: ListView.separated(
            padding: EdgeInsets.symmetric(horizontal: 20.w),
            scrollDirection: Axis.horizontal,
            itemCount: products.length,
            separatorBuilder: (_, __) => SizedBox(width: 16.w),
            itemBuilder: (context, index) {
              final product = products[index];
              final store = storesMap[product.shopId];
              return SizedBox(
                width: 170,
                child: ProductCard(
                  product: product,
                  store: store,
                  heroTagSuffix: 'recent_$index',
                  onTap: () => context.push('/product/${product.id}'),
                ),
              );
            },
          ),
        ),
        SizedBox(height: 32.h),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// NEARBY STORES SECTION
// ═══════════════════════════════════════════════════════════════

class _NearbyStoresSection extends ConsumerWidget {
  const _NearbyStoresSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nearbyAsync = ref.watch(nearbyStoresProvider);

    return nearbyAsync.when(
      loading: () => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
              title: 'متاجر قريبة منك', icon: hi.HeroIcons.mapPin),
          SizedBox(height: 16.h),
          SizedBox(
            height: 200,
            child: Shimmer.fromColors(
              baseColor: AppColors.neutral100,
              highlightColor: AppColors.neutral50,
              child: ListView.separated(
                padding: EdgeInsets.symmetric(horizontal: 20.w),
                scrollDirection: Axis.horizontal,
                itemCount: 4,
                separatorBuilder: (_, __) => SizedBox(width: 12.w),
                itemBuilder: (_, __) => Container(
                  width: 160,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16.r),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: 32.h),
        ],
      ),
      error: (_, __) => const SizedBox.shrink(),
      data: (result) {
        if (result.permissionDenied || result.stores.isEmpty) {
          return const SizedBox.shrink();
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: 'متاجر قريبة منك',
              icon: hi.HeroIcons.mapPin,
              onViewAll: () => context.push('/stores'),
            ),
            SizedBox(height: 16.h),
            SizedBox(
              height: 200,
              child: ListView.separated(
                padding: EdgeInsets.symmetric(horizontal: 20.w),
                scrollDirection: Axis.horizontal,
                itemCount: result.stores.length,
                separatorBuilder: (_, __) => SizedBox(width: 12.w),
                itemBuilder: (context, index) {
                  final store = result.stores[index];
                  return _NearbyStoreCard(store: store);
                },
              ),
            ),
            SizedBox(height: 32.h),
          ],
        );
      },
    );
  }
}

class _NearbyStoreCard extends StatelessWidget {
  final Store store;
  const _NearbyStoreCard({required this.store});

  @override
  Widget build(BuildContext context) {
    final distText = store.distanceKm != null
        ? store.distanceKm! < 1
            ? '${(store.distanceKm! * 1000).toInt()} م'
            : '${store.distanceKm!.toStringAsFixed(1)} كم'
        : '';

    return GestureDetector(
      onTap: () => context.push('/store/${store.id}'),
      child: Container(
        width: 155.w,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            // Cover + logo
            ClipRRect(
              borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
              child: SizedBox(
                height: 80.h,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CachedNetworkImage(
                      imageUrl: store.coverUrl ??
                          'https://placehold.co/300x100/1a1a2e/ffffff/png?text=${Uri.encodeComponent(store.name)}',
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppColors.primary500,
                              AppColors.primary700
                            ],
                          ),
                        ),
                      ),
                      errorWidget: (context, url, error) => Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppColors.primary500,
                              AppColors.primary700
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Distance badge
                    if (distText.isNotEmpty)
                      Positioned(
                        top: 6.h,
                        right: 6.w,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 7.w, vertical: 3.h),
                          decoration: BoxDecoration(
                            color: AppColors.primary600.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const hi.HeroIcon(
                                hi.HeroIcons.mapPin,
                                size: 9,
                                color: Colors.white,
                              ),
                              SizedBox(width: 3.w),
                              Text(
                                distText,
                                style: GoogleFonts.cairo(
                                  fontSize: 9.sp,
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
            ),
            // Info
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(10.w, 8.h, 10.w, 8.h),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      store.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cairo(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColors.neutral900,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      store.category ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(
                        fontSize: 10.sp,
                        color: AppColors.neutral500,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.star_rounded,
                            size: 12, color: Colors.amber),
                        SizedBox(width: 2.w),
                        Text(
                          store.rating == 0
                              ? 'جديد'
                              : store.rating.toStringAsFixed(1),
                          style: GoogleFonts.cairo(
                            fontSize: 10.sp,
                            fontWeight: FontWeight.w600,
                            color: AppColors.neutral700,
                          ),
                        ),
                      ],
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
