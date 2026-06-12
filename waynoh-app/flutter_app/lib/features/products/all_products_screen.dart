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

class AllProductsScreen extends ConsumerStatefulWidget {
  const AllProductsScreen({super.key});

  @override
  ConsumerState<AllProductsScreen> createState() => _AllProductsScreenState();
}

class _AllProductsScreenState extends ConsumerState<AllProductsScreen> {
  List<String> _quickFilters = [];
  Map<String, dynamic> _appliedFilters = {};
  late final List<FilterGroupModel> _filterGroups;

  @override
  void initState() {
    super.initState();
    _filterGroups = FilterGroupModel.defaultProductFilters();
  }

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

  CategoryProductsParams get _currentParams {
    final combined = <String, dynamic>{
      ..._appliedFilters,
    };
    
    // Map quick filters to backend parameters
    for (String qf in _quickFilters) {
      if (qf == 'متجر فعلي') combined['store_type'] = 'physical';
      if (qf == 'أونلاين') combined['store_type'] = 'online';
      if (qf == 'في عمّان') combined['city'] = 'amman';
      if (qf == 'الأكثر مبيعاً') combined['sort'] = 'bestsellers';
    }

    return CategoryProductsParams(
      categoryName: '', // Empty for all products
      filters: combined,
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
    // We can reuse the categoryProductsProvider by passing an empty category name
    // Assuming the backend handles empty category as "all products"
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
          leading: IconButton(
            icon: const HeroIcon(HeroIcons.arrowRight),
            color: AppColors.primaryColor,
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text(
            'كل المنتجات',
            style: GoogleFonts.cairo(
              fontSize: 17.sp,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryColor,
            ),
          ),
          actions: [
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
                        heroTagSuffix: 'all_products_$index',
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
