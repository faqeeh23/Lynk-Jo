import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shimmer/shimmer.dart';

import '../../core/models/filter_group_model.dart';
import '../../core/providers/search_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/cards/product_card.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/filter_bottom_sheet.dart';
import '../../shared/widgets/sticky_filters_bar.dart';

class CategoryProductsScreen extends ConsumerStatefulWidget {
  final String categoryName;
  final String? audience; // optional: passed when navigating from an audience-based parent (e.g. women's hoodie)

  const CategoryProductsScreen({super.key, required this.categoryName, this.audience});

  @override
  ConsumerState<CategoryProductsScreen> createState() =>
      _CategoryProductsScreenState();
}

class _CategoryProductsScreenState
    extends ConsumerState<CategoryProductsScreen> {
  // Quick chips (StickyFiltersBar) selections — applied immediately to query
  List<String> _quickFilters = [];

  // Full filter selections from the BottomSheet — applied only on tap
  Map<String, dynamic> _appliedFilters = {};

  // The filter groups to show in the bottom sheet
  late final List<FilterGroupModel> _filterGroups;

  @override
  void initState() {
    super.initState();
    _filterGroups = FilterGroupModel.defaultProductFilters();
  }

  /// Opens the premium Filter Bottom Sheet
  void _openFilterSheet() {
    FilterBottomSheet.show(
      context,
      filterGroups: _filterGroups,
      initialFilters: _appliedFilters,
      onApplyFilters: (filters) {
        setState(() {
          _appliedFilters = filters;
        });
      },
    );
  }

  /// Build the query parameters from both quick filter chips and bottom sheet
  CategoryProductsParams get _currentParams {
    // Convert bottom-sheet display keys into backend query params.
    final combined = <String, dynamic>{};
    for (final entry in _appliedFilters.entries) {
      final k = entry.key;
      final v = entry.value;
      if (v == null) continue;

      if (k == 'نوع المتجر') {
        if (v == 'متجر فعلي') combined['store_type'] = 'physical';
        if (v == 'أونلاين') combined['store_type'] = 'online';
        continue;
      }

      if (k.startsWith('السعر')) {
        // Serialized from RangeValues as {'min': int, 'max': int}
        if (v is Map) {
          final minV = v['min'];
          final maxV = v['max'];
          if (minV != null) combined['price_min'] = minV;
          if (maxV != null) combined['price_max'] = maxV;
        }
        continue;
      }

      // Not supported by backend yet (sizes/colors/etc). Skip to avoid no-op params.
    }
    
    // Map quick filters to backend parameters
    for (String qf in _quickFilters) {
      if (qf == 'متجر فعلي') combined['store_type'] = 'physical';
      if (qf == 'أونلاين') combined['store_type'] = 'online';
      if (qf == 'في عمّان') combined['city'] = 'عمان';
      if (qf == 'الأكثر مبيعاً') combined['sort'] = 'bestsellers';
    }

    return CategoryProductsParams(
      categoryName: widget.categoryName,
      filters: {
        ...combined,
        // Preserve parent audience filter (e.g. women=women when browsing women's hoodie)
        if (widget.audience != null && widget.audience!.isNotEmpty)
          'audience': widget.audience!,
      },
    );
  }

  int get _totalActiveFilters {
    int count = 0;
    for (final v in _appliedFilters.values) {
      if (v == null) continue;
      if (v is List && v.isEmpty) continue;
      count++;
    }
    return count + _quickFilters.length;
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(categoryProductsProvider(_currentParams));

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          centerTitle: true,
          // RTL-adapted back button
          leading: IconButton(
            icon: const HeroIcon(HeroIcons.arrowRight),
            color: AppColors.primaryColor,
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text(
            widget.categoryName,
            style: GoogleFonts.cairo(
              fontSize: 17.sp,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryColor,
            ),
          ),
          actions: [
            // Filter button with active badge
            Stack(
              clipBehavior: Clip.none,
              children: [
                IconButton(
                  icon: const Icon(Icons.tune_rounded),
                  color: AppColors.primaryColor,
                  onPressed: _openFilterSheet,
                ),
                if (_totalActiveFilters > 0)
                  PositionedDirectional(
                    top: 8.h,
                    end: 6.w,
                    child: Container(
                      width: 16.w,
                      height: 16.w,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8453C),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: Center(
                        child: Text(
                          '$_totalActiveFilters',
                          style: GoogleFonts.cairo(
                            fontSize: 9.sp,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(width: 4.w),
          ],
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(1.h),
            child: Divider(
                color: AppColors.neutral100, height: 1, thickness: 1),
          ),
        ),

        body: Column(
          children: [
            // ── Quick Chips Bar (StickyFiltersBar) ──────────────────
            Container(
              color: Colors.white,
              child: StickyFiltersBar(
                availableFilters: const [
                  'متجر فعلي',
                  'أونلاين',
                  'في عمّان',
                  'الأكثر مبيعاً',
                ],
                selectedFilters: _quickFilters,
                onFiltersChanged: (newFilters) {
                  setState(() {
                    _quickFilters = newFilters;
                  });
                },
              ),
            ),

            // ── Result Summary bar ───────────────────────────────────
            productsAsync.maybeWhen(
              data: (products) => Container(
                color: Colors.white,
                padding:
                    EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${products.length} نتيجة',
                      style: GoogleFonts.cairo(
                        fontSize: 12.sp,
                        color: AppColors.neutral500,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    // Active filter chips summary
                    if (_totalActiveFilters > 0)
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _appliedFilters.clear();
                            _quickFilters.clear();
                          });
                        },
                        child: Row(
                          children: [
                            Icon(Icons.close_rounded,
                                size: 14.sp, color: const Color(0xFFE8453C)),
                            SizedBox(width: 4.w),
                            Text(
                              'مسح الفلاتر',
                              style: GoogleFonts.cairo(
                                fontSize: 12.sp,
                                color: const Color(0xFFE8453C),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              orElse: () => const SizedBox.shrink(),
            ),

            Divider(color: AppColors.neutral100, height: 1),

            // ── Product Grid ─────────────────────────────────────────
            Expanded(
              child: productsAsync.when(
                loading: () => _buildShimmerGrid(),
                error: (err, _) => EmptyStateWidget(
                  icon: HeroIcons.exclamationTriangle,
                  title: 'حدث خطأ',
                  subtitle: 'تعذّر تحميل المنتجات. تحقق من اتصالك.',
                  onAction: () => ref.refresh(
                      categoryProductsProvider(_currentParams).future),
                  actionText: 'إعادة المحاولة',
                ),
                data: (products) {
                  if (products.isEmpty) {
                    return EmptyStateWidget(
                      icon: HeroIcons.shoppingBag,
                      title: 'لا توجد منتجات',
                      subtitle:
                          'لا توجد منتجات مطابقة لهذه الفلاتر. جرّب تعديل الفلتر.',
                      onAction: () {
                        setState(() {
                          _appliedFilters.clear();
                          _quickFilters.clear();
                        });
                      },
                      actionText: 'مسح الفلاتر',
                    );
                  }
                  return GridView.builder(
                    padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 100.h),
                    physics: const BouncingScrollPhysics(),
                    gridDelegate:
                        SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.50,
                      crossAxisSpacing: 12.w,
                      mainAxisSpacing: 16.h,
                    ),
                    itemCount: products.length,
                    itemBuilder: (context, index) {
                      final product = products[index];
                      return ProductCard(
                        product: product,
                        heroTagSuffix:
                            'category_${widget.categoryName}_$index',
                        onTap: () => context.push('/product/${product.id}'),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Shimmer Loading Grid (2 columns × 4 rows) ──────────────────────────
  Widget _buildShimmerGrid() {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade200,
      highlightColor: Colors.grey.shade100,
      child: GridView.builder(
        padding: EdgeInsets.all(16.w),
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.50,
          crossAxisSpacing: 12.w,
          mainAxisSpacing: 16.h,
        ),
        itemCount: 8,
        itemBuilder: (_, __) => Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20.r),
          ),
        ),
      ),
    );
  }
}
