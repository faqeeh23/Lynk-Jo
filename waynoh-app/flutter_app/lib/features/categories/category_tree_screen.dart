import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart' as hi;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';

import '../../core/theme/app_colors.dart';
import '../../core/providers/category_tree_provider.dart';
import '../../core/providers/search_provider.dart';
import '../../shared/widgets/sticky_filters_bar.dart';
import '../../core/models/category_model.dart';
import '../../core/utils/category_asset_images.dart';
import '../../shared/cards/product_card.dart';

class CategoryTreeScreen extends ConsumerStatefulWidget {
  const CategoryTreeScreen({super.key});

  @override
  ConsumerState<CategoryTreeScreen> createState() => _CategoryTreeScreenState();
}

class _CategoryTreeScreenState extends ConsumerState<CategoryTreeScreen> {
  String? _selectedMainCategoryId;
  String? _selectedSideTab;
  List<String> _quickFilters = [];

  @override
  void initState() {
    super.initState();
  }

  String? _getAudienceFor(Category cat) {
    if (cat.nameAr == 'نسائي') return 'women';
    if (cat.nameAr == 'رجالي') return 'men';
    if (cat.nameAr == 'أطفال') return 'kids';
    return null;
  }

  List<String> _getSideTabsFor(Category mainCat) {
    final name = mainCat.nameAr;
    switch (name) {
      case 'الكل':
        return ['مضاف حديثاً', 'الأكثر مبيعاً'];
      case 'نسائي':
        return ['جميعها', 'ملابس', 'أحذية', 'حقائب وإكسسوارات', 'مضاف حديثاً'];
      case 'رجالي':
        return ['جميعها', 'ملابس', 'أحذية', 'إكسسوارات', 'مضاف حديثاً'];
      case 'أطفال':
        return ['جميعها', 'ملابس', 'أحذية', 'مضاف حديثاً'];
      case 'العطور':
        return ['جميعها', 'عطر نسائي', 'عطر رجالي', 'عطر مختلط', 'مضاف حديثاً'];
      case 'تجميل':
        return ['جميعها', 'مكياج', 'عناية بالبشرة', 'عناية بالشعر', 'مضاف حديثاً'];
      default:
        return ['جميعها', 'مضاف حديثاً'];
    }
  }

  CategoryProductsParams _buildProductParams(Category mainCat, String sideTab) {
    final Map<String, dynamic> filters = {};

    for (String qf in _quickFilters) {
      if (qf == 'متجر فعلي') filters['store_type'] = 'physical';
      if (qf == 'أونلاين') filters['store_type'] = 'online';
      if (qf == 'في عمّان') filters['city'] = 'amman';
    }

    final audience = _getAudienceFor(mainCat);
    if (audience != null) filters['audience'] = audience;

    if (sideTab != 'جميعها' && sideTab != 'مضاف حديثاً' && sideTab != 'الأكثر مبيعاً') {
      if (sideTab == 'ملابس') {
        filters['category'] = 'ملابس';
      } else if (sideTab == 'أحذية') {
        filters['category'] = 'أحذية';
      } else if (sideTab.contains('إكسسوارات')) {
        filters['category'] = 'إكسسوارات';
      } else if (mainCat.nameAr == 'العطور') {
        filters['category'] = 'عطور';
      } else if (mainCat.nameAr == 'تجميل') {
        filters['category'] = 'تجميل';
      }
    }

    return CategoryProductsParams(
      categoryName: mainCat.id == 'all_products' ? '' : mainCat.nameAr,
      filters: filters,
      sort: sideTab == 'مضاف حديثاً' ? 'newest'
           : sideTab == 'الأكثر مبيعاً' ? 'bestsellers'
           : null,
    );
  }

  static IconData _getCategoryIcon(String nameAr) {
    const iconMap = <String, IconData>{
      'نسائي': Icons.female_rounded,
      'رجالي': Icons.male_rounded,
      'أطفال': Icons.child_care_rounded,
      'تجميل': Icons.brush_rounded,
      'العطور': Icons.spa_rounded,
    };
    return iconMap[nameAr] ?? Icons.category_rounded;
  }

  Widget _categoryDiscFallback(
    Category category, {
    String? parentAudience,
    String? mainCategoryNameAr,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Center(
        child: Icon(
          _getCategoryIcon(category.nameAr),
          color: Colors.grey.shade700,
          size: 28.sp,
        ),
      ),
    );
  }

  Widget _buildTopSearchBar() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => context.push('/search'),
      child: Container(
        height: 38.h,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(4.r),
          border: Border.all(color: Colors.grey.shade300, width: 1.5),
        ),
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 10.w),
                child: Text(
                  'ابحث عن المنتجات هنا...',
                  style: GoogleFonts.cairo(
                    color: Colors.grey.shade500,
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            GestureDetector(
              onTap: () => context.push('/visual-search'),
              child: Icon(Icons.camera_alt_outlined, color: Colors.grey.shade600, size: 20.sp),
            ),
            SizedBox(width: 8.w),
            Container(
              width: 44.w,
              height: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.primaryColor,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(3.r),
                  bottomLeft: Radius.circular(3.r),
                ),
              ),
              child: Icon(Icons.search, color: Colors.white, size: 20.sp),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopTabs(List<Category> mainCategories) {
    final topTabs = [
      Category(id: 'all_products', nameAr: 'الكل', order: 0),
      ...mainCategories
    ];

    if (_selectedMainCategoryId == null && topTabs.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        setState(() {
          _selectedMainCategoryId = topTabs.first.id;
          _selectedSideTab = _getSideTabsFor(topTabs.first).first;
        });
      });
    }

    return Container(
      height: 44.h,
      color: Colors.white,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: topTabs.length,
        itemBuilder: (context, index) {
          final cat = topTabs[index];
          final isSelected = cat.id == _selectedMainCategoryId;
          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedMainCategoryId = cat.id;
                _selectedSideTab = _getSideTabsFor(cat).first;
              });
            },
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: isSelected ? AppColors.primaryColor : Colors.transparent,
                    width: 2.h,
                  ),
                ),
              ),
              child: Text(
                cat.nameAr,
                style: GoogleFonts.cairo(
                  fontSize: 14.sp,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                  color: isSelected ? AppColors.primaryColor : Colors.grey.shade600,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSideMenu(Category mainCat) {
    final tabs = _getSideTabsFor(mainCat);
    return Container(
      width: 90.w,
      color: const Color(0xFFF9F9F9),
      child: ListView.builder(
        itemCount: tabs.length,
        itemBuilder: (context, index) {
          final tab = tabs[index];
          final isSelected = tab == _selectedSideTab;
          return GestureDetector(
            onTap: () => setState(() => _selectedSideTab = tab),
            child: Container(
              padding: EdgeInsets.symmetric(vertical: 16.h, horizontal: 8.w),
              color: isSelected ? Colors.white : Colors.transparent,
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    if (isSelected) Container(width: 3.w, color: AppColors.primaryColor),
                    SizedBox(width: 6.w),
                    Expanded(
                      child: Text(
                        tab,
                        style: GoogleFonts.cairo(
                          fontSize: 12.sp,
                          height: 1.3,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                          color: isSelected ? AppColors.primaryColor : Colors.grey.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSubCategoryItem(
    Category category, {
    String? parentAudience,
    String? mainCategoryNameAr,
  }) {
    return GestureDetector(
      onTap: () {
        final audience = parentAudience ?? _getAudienceFor(category);
        if (audience != null && audience.isNotEmpty) {
          context.pushNamed(
            'category',
            pathParameters: {'name': category.nameAr},
            queryParameters: {'audience': audience},
          );
        } else {
          context.pushNamed('category', pathParameters: {'name': category.nameAr});
        }
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Expanded(
            child: Builder(builder: (context) {
              final url = category.iconUrl;
              if (url != null && url.isNotEmpty) {
                return Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: const BoxDecoration(shape: BoxShape.circle),
                  child: url.startsWith('http')
                      ? CachedNetworkImage(
                          imageUrl: url,
                          fit: BoxFit.cover,
                          placeholder: (context, _) => Shimmer.fromColors(
                            baseColor: Colors.grey[200]!,
                            highlightColor: Colors.grey[100]!,
                            child: Container(color: Colors.white),
                          ),
                          errorWidget: (context, _, __) {
                            final local = categoryLocalAssetPath(
                              category.nameAr,
                              parentAudience: parentAudience,
                              mainCategoryNameAr: mainCategoryNameAr,
                            );
                            if (local != null) {
                              return Image.asset(
                                local,
                                fit: BoxFit.cover,
                                errorBuilder: (context, _, __) => _categoryDiscFallback(
                                  category,
                                  parentAudience: parentAudience,
                                  mainCategoryNameAr: mainCategoryNameAr,
                                ),
                              );
                            }
                            return _categoryDiscFallback(
                              category,
                              parentAudience: parentAudience,
                              mainCategoryNameAr: mainCategoryNameAr,
                            );
                          },
                        )
                      : Image.asset(
                          url,
                          fit: BoxFit.cover,
                          errorBuilder: (context, _, __) => _categoryDiscFallback(
                            category,
                            parentAudience: parentAudience,
                            mainCategoryNameAr: mainCategoryNameAr,
                          ),
                        ),
                );
              }
              final local = categoryLocalAssetPath(
                category.nameAr,
                parentAudience: parentAudience,
                mainCategoryNameAr: mainCategoryNameAr,
              );
              if (local != null) {
                return Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: const BoxDecoration(shape: BoxShape.circle),
                  child: Image.asset(
                    local,
                    fit: BoxFit.cover,
                    errorBuilder: (context, _, __) => _categoryDiscFallback(
                      category,
                      parentAudience: parentAudience,
                      mainCategoryNameAr: mainCategoryNameAr,
                    ),
                  ),
                );
              }
              return _categoryDiscFallback(
                category,
                parentAudience: parentAudience,
                mainCategoryNameAr: mainCategoryNameAr,
              );
            }),
          ),
          SizedBox(height: 6.h),
          Text(
            category.nameAr,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.cairo(
              fontSize: 11.sp,
              height: 1.1,
              fontWeight: FontWeight.w600,
              color: AppColors.neutral800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainContent(Category mainCat) {
    final mainCatId = mainCat.id;
    final mainCatName = mainCat.nameAr;
    
    if (mainCatId == 'all_products') {
      final mainCatsAsync = ref.watch(mainCategoriesProvider);
      final productsAsync = ref.watch(categoryProductsProvider(const CategoryProductsParams(categoryName: '')));

      return CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.all(12.w),
            sliver: SliverToBoxAdapter(
              child: Text(
                'جميع الأقسام',
                style: GoogleFonts.cairo(fontSize: 15.sp, fontWeight: FontWeight.bold, color: Colors.black),
              ),
            ),
          ),
          mainCatsAsync.when(
            data: (mainCats) => SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: 12.w),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  childAspectRatio: 0.75,
                  crossAxisSpacing: 12.w,
                  mainAxisSpacing: 16.h,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) => _buildSubCategoryItem(mainCats[index]),
                  childCount: mainCats.length,
                ),
              ),
            ),
            loading: () => const SliverToBoxAdapter(child: Center(child: CircularProgressIndicator())),
            error: (_, __) => const SliverToBoxAdapter(child: SizedBox()),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(12.w, 20.h, 12.w, 0),
            sliver: SliverToBoxAdapter(
              child: Text(
                _selectedSideTab == 'الأكثر مبيعاً' ? '🔥 الأكثر مبيعاً' : '🆕 مضاف حديثاً',
                style: GoogleFonts.cairo(fontSize: 15.sp, fontWeight: FontWeight.bold, color: Colors.black),
              ),
            ),
          ),
          productsAsync.when(
            data: (products) {
              if (products.isEmpty) {
                 return SliverToBoxAdapter(child: Center(child: Text("لا توجد منتجات", style: GoogleFonts.cairo())));
              }
              return SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: 12.w).copyWith(bottom: 100.h),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.50,
                    crossAxisSpacing: 10.w,
                    mainAxisSpacing: 12.h,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      return ProductCard(
                        product: products[index],
                        heroTagSuffix: 'tree_all_$index',
                        onTap: () => context.push('/product/${products[index].id}'),
                      );
                    },
                    childCount: products.length,
                  ),
                ),
              );
            },
            loading: () => SliverToBoxAdapter(child: SizedBox(height: 200.h, child: const Center(child: CircularProgressIndicator()))),
            error: (_, __) => SliverToBoxAdapter(child: SizedBox(height: 200.h, child: const Center(child: Icon(Icons.error, color: Colors.red)))),
          ),
        ],
      );
    }

    final subCategoriesAsync = ref.watch(subCategoriesProvider(mainCatId));
    
    return subCategoriesAsync.when(
      data: (allSubs) {
        final sideTab = _selectedSideTab ?? '';
        final filtered = allSubs.where((c) {
            if (sideTab == 'جميعها' || sideTab == 'مضاف حديثاً' || sideTab == 'الأكثر مبيعاً') return true;
            if (sideTab == 'ملابس') return c.nameAr.contains('فستان') || c.nameAr.contains('تيشيرت') || c.nameAr.contains('بنطلون') || c.nameAr.contains('قميص');
            if (sideTab == 'أحذية') return c.nameAr.contains('حذاء');
            if (sideTab.contains('إكسسوارات')) return c.nameAr.contains('حقيبة') || c.nameAr.contains('ساعة') || c.nameAr.contains('نظارة');
            return true;
        }).toList();

        final displayList = (filtered.isEmpty && sideTab != 'جميعها') ? allSubs : filtered;

        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.all(12.w),
              sliver: SliverToBoxAdapter(
                child: Text(
                  sideTab == 'جميعها' ? 'جميع الأقسام' : sideTab,
                  style: GoogleFonts.cairo(fontSize: 15.sp, fontWeight: FontWeight.bold, color: Colors.black),
                ),
              ),
            ),
            if (displayList.isNotEmpty)
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: 12.w),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    childAspectRatio: 0.75,
                    crossAxisSpacing: 12.w,
                    mainAxisSpacing: 16.h,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => _buildSubCategoryItem(
                      displayList[index],
                      parentAudience: _getAudienceFor(mainCat),
                      mainCategoryNameAr: mainCat.nameAr,
                    ),
                    childCount: displayList.length,
                  ),
                ),
              )
            else
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(24.w),
                  child: Center(
                    child: Text('لا توجد أقسام هنا', style: GoogleFonts.cairo(color: Colors.grey)),
                  ),
                ),
              ),

            SliverPadding(
              padding: EdgeInsets.fromLTRB(12.w, 20.h, 12.w, 0),
              sliver: SliverToBoxAdapter(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      sideTab,
                      style: GoogleFonts.cairo(fontSize: 15.sp, fontWeight: FontWeight.bold, color: Colors.black),
                    ),
                    GestureDetector(
                      onTap: () {
                        final audience = _getAudienceFor(mainCat);
                        context.pushNamed(
                          'category',
                          pathParameters: {'name': mainCatName},
                          queryParameters: audience != null ? {'audience': audience} : {},
                        );
                      },
                      child: Text(
                        'عرض الكل',
                        style: GoogleFonts.cairo(
                          fontSize: 12.sp,
                          color: AppColors.primaryColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.only(top: 8.h, bottom: 8.h),
                child: StickyFiltersBar(
                  availableFilters: const ['متجر فعلي', 'أونلاين', 'في عمّان'],
                  selectedFilters: _quickFilters,
                  onFiltersChanged: (newFilters) => setState(() => _quickFilters = newFilters),
                ),
              ),
            ),

            Builder(builder: (context) {
              final params = _buildProductParams(mainCat, sideTab);
              final productsAsync = ref.watch(categoryProductsProvider(params));
              return productsAsync.when(
                data: (products) {
                  if (products.isEmpty) {
                    return SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 24.h),
                        child: Center(child: Text('لا توجد منتجات', style: GoogleFonts.cairo(color: Colors.grey))),
                      ),
                    );
                  }
                  return SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: 12.w).copyWith(bottom: 100.h),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 0.50,
                        crossAxisSpacing: 10.w,
                        mainAxisSpacing: 12.h,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => ProductCard(
                          product: products[index],
                          heroTagSuffix: 'tree_${mainCatName}_${sideTab}_$index',
                          onTap: () => context.push('/product/${products[index].id}'),
                        ),
                        childCount: products.length > 20 ? 20 : products.length,
                      ),
                    ),
                  );
                },
                loading: () => const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()))),
                error: (_, __) => const SliverToBoxAdapter(child: SizedBox()),
              );
            }),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => const Center(child: Icon(Icons.error_outline, color: Colors.red)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mainCategoriesAsync = ref.watch(mainCategoriesProvider);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          titleSpacing: 16.w,
          title: Row(
            children: [
              Expanded(child: _buildTopSearchBar()),
              SizedBox(width: 8.w),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: const hi.HeroIcon(hi.HeroIcons.heart, style: hi.HeroIconStyle.outline),
                onPressed: () => context.push('/favorites'),
              ),
            ],
          ),
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(45.h), 
            child: mainCategoriesAsync.when(
              data: (mainCategories) => _buildTopTabs(mainCategories),
              loading: () => SizedBox(height: 44.h, child: const Center(child: LinearProgressIndicator())),
              error: (_, __) => const SizedBox(),
            ),
          ),
        ),
        body: mainCategoriesAsync.when(
          data: (mainCategories) {
            // Current main category for sidebar and product grid
            final currentCategory = [
              Category(id: 'all_products', nameAr: 'الكل', order: 0),
              ...mainCategories
            ].firstWhere((c) => c.id == _selectedMainCategoryId, orElse: () => mainCategories.first);

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSideMenu(currentCategory),
                Expanded(
                  child: Container(
                    color: Colors.white,
                    child: _selectedMainCategoryId == null 
                        ? const SizedBox() 
                        : _buildMainContent(currentCategory),
                  ),
                )
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => const Center(child: Text("حدث خطأ")),
        ),
      ),
    );
  }
}

