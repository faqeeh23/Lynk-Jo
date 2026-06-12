import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/models/product_model.dart';
import '../../../core/providers/repository_providers.dart';
import '../../../shared/cards/product_card.dart';
import '../../../core/theme/app_colors.dart';

/// Infinite scroll product list with lazy loading and viewport awareness
/// Supports filtering by category and/or shopId
class InfiniteProductList extends ConsumerStatefulWidget {
  final String? category;
  final String? shopId;

  const InfiniteProductList({
    super.key,
    this.category,
    this.shopId,
  });

  @override
  ConsumerState<InfiniteProductList> createState() =>
      _InfiniteProductListState();
}

class _InfiniteProductListState extends ConsumerState<InfiniteProductList> {
  final ScrollController _scrollController = ScrollController();

  List<Product> _products = [];
  bool _isLoading = false;
  bool _hasMore = true;
  int _currentPage = 0;
  static const int _pageSize = 20;

  @override
  void initState() {
    super.initState();
    _loadInitialProducts();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.8) {
      _loadMoreProducts();
    }
  }

  Future<void> _loadInitialProducts() async {
    setState(() {
      _isLoading = true;
      _products = [];
      _currentPage = 0;
      _hasMore = true;
    });

    await _loadMoreProducts();
  }

  Future<void> _loadMoreProducts() async {
    if (_isLoading && _products.isNotEmpty) return;
    if (!_hasMore) return;

    setState(() => _isLoading = true);

    try {
      final result = await ref.read(productRepositoryProvider).getProducts(
            category: widget.category,
            storeId: widget.shopId,
            limit: _pageSize,
            offset: _currentPage * _pageSize,
          );
      final newProducts = result.getOrElse((_) => []);

      if (mounted) {
        setState(() {
          _products.addAll(newProducts);
          _currentPage++;
          _hasMore = newProducts.length == _pageSize;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('[INFINITE LIST] Error loading products: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_products.isEmpty && _isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary500),
      );
    }

    if (_products.isEmpty && !_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.shopping_bag_outlined,
                size: 60, color: Colors.grey[300]),
            SizedBox(height: 12.h),
            Text(
              'لا توجد منتجات',
              style: TextStyle(color: Colors.grey[500], fontSize: 16.sp),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary500,
      onRefresh: _loadInitialProducts,
      child: GridView.builder(
        controller: _scrollController,
        padding: EdgeInsets.all(16.w),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 200,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.55,
        ),
        itemCount: _products.length + (_hasMore ? 2 : 0),
        itemBuilder: (context, index) {
          if (index >= _products.length) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary500),
            );
          }

          final product = _products[index];

          return RepaintBoundary(
            child: ProductCard(
              product: product,
              heroTagSuffix: 'infinite_list_${product.id}',
              onTap: () => context.push('/product/${product.id}'),
            ),
          );
        },
      ),
    );
  }
}
