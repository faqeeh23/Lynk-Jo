import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/theme/app_colors.dart';
import 'presentation/providers/merchant_repository_provider.dart';
import 'models/inventory.dart';
import 'services/inventory_api.dart';
import 'widgets/inventory_quick_edit_dialog.dart'; // F13

// ─────────────────────────────────────────────────────────────────────────────
// F13: MERCHANT INVENTORY SCREEN
// Displays all merchant products with stock levels and inline editing.
// Red highlight for low stock (≤ threshold), out-of-stock badge shown.
// ─────────────────────────────────────────────────────────────────────────────

class MerchantInventoryScreen extends ConsumerStatefulWidget {
  final String storeId;
  const MerchantInventoryScreen({super.key, required this.storeId});

  @override
  ConsumerState<MerchantInventoryScreen> createState() =>
      _MerchantInventoryScreenState();
}

class _MerchantInventoryScreenState
    extends ConsumerState<MerchantInventoryScreen> {
  List<Map<String, dynamic>> _products = [];
  bool _isLoading = true;
  String? _error;
  final int _lowStockThreshold = 5;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    final result = await ref
        .read(merchantRepositoryProvider)
        .getInventory(widget.storeId, limit: 200);
    if (mounted) {
      result.fold(
        (f) => setState(() {
          _error = f.message;
          _isLoading = false;
        }),
        (data) {
          final list = (data['products'] as List?) ?? [];
          setState(() {
            _products = list.cast<Map<String, dynamic>>();
            _isLoading = false;
          });
        },
      );
    }
  }

  List<Map<String, dynamic>> get _filtered {
    if (_searchQuery.isEmpty) return _products;
    final q = _searchQuery.toLowerCase();
    return _products.where((p) {
      final name = (p['name_ar'] ?? p['name'] ?? '').toString().toLowerCase();
      return name.contains(q);
    }).toList();
  }

  int get _lowStockCount => _products
      .where((p) => _stockOf(p) <= _lowStockThreshold && _stockOf(p) > 0)
      .length;
  int get _outOfStockCount => _products.where((p) => _stockOf(p) == 0).length;

  int _stockOf(Map<String, dynamic> p) {
    final v = p['stock_count'] ?? p['stock'] ?? p['quantity'];
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? 0;
    return 0;
  }

  Color _stockColor(int stock) {
    if (stock == 0) return AppColors.error500;
    if (stock <= _lowStockThreshold) return const Color(0xFFF59E0B);
    return AppColors.success500;
  }

  Future<void> _openQuickEdit(Map<String, dynamic> product) async {
    final inventoryApi = ref.read(inventoryApiProvider);
    final updated = await showDialog<bool>(
      context: context,
        builder: (_) => InventoryQuickEditDialog(
        productId: '${product['id'] ?? ''}',
        productName: product['name_ar'] ?? product['name'] ?? '',
        currentStock: _stockOf(product),
        inventoryApi: inventoryApi,
      ),
    );
    if (updated == true) _loadProducts();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.neutral50,
        appBar: AppBar(
          title: Text(
            'إدارة المخزون',
            style: GoogleFonts.cairo(fontWeight: FontWeight.w700),
          ),
          centerTitle: true,
          backgroundColor: Colors.white,
          elevation: 0,
          actions: [
            IconButton(
              onPressed: _loadProducts,
              icon: const Icon(Icons.refresh),
              tooltip: 'تحديث',
            ),
          ],
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? _buildError()
                : Column(
                    children: [
                      _buildSummaryBanner(),
                      _buildSearchBar(),
                      Expanded(child: _buildProductList()),
                    ],
                  ),
      ),
    );
  }

  Widget _buildSummaryBanner() {
    if (_lowStockCount == 0 && _outOfStockCount == 0) {
      return const SizedBox.shrink();
    }
    return Container(
      margin: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 0),
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: _outOfStockCount > 0
            ? AppColors.error500.withValues(alpha: 0.08)
            : const Color(0xFFF59E0B).withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(
          color: _outOfStockCount > 0
              ? AppColors.error500.withValues(alpha: 0.25)
              : const Color(0xFFF59E0B).withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.warning_amber_rounded,
            color: _outOfStockCount > 0
                ? AppColors.error500
                : const Color(0xFFF59E0B),
            size: 22,
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Text(
              _outOfStockCount > 0
                  ? 'يوجد $_outOfStockCount منتج نفذت كميته و $_lowStockCount منتج بكمية منخفضة'
                  : 'يوجد $_lowStockCount منتج بكمية أقل من $_lowStockThreshold قطع',
              style: GoogleFonts.cairo(
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
                color: _outOfStockCount > 0
                    ? AppColors.error600
                    : const Color(0xFFB45309),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 4.h),
      child: TextField(
        onChanged: (v) => setState(() => _searchQuery = v),
        decoration: InputDecoration(
          hintText: 'بحث عن منتج...',
          hintStyle: GoogleFonts.cairo(color: AppColors.neutral400),
          prefixIcon: const Icon(Icons.search, color: AppColors.neutral400),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14.r),
            borderSide: const BorderSide(color: AppColors.neutral200),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14.r),
            borderSide: const BorderSide(color: AppColors.neutral200),
          ),
          contentPadding:
              EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        ),
        style: GoogleFonts.cairo(),
      ),
    );
  }

  Widget _buildProductList() {
    final products = List<Map<String, dynamic>>.from(_filtered);
    if (products.isEmpty) {
      return Center(
        child: Text(
          'لا توجد منتجات',
          style:
              GoogleFonts.cairo(color: AppColors.neutral400, fontSize: 15.sp),
        ),
      );
    }

    // Sort: out-of-stock first, then low-stock, then normal
    products.sort((a, b) => _stockOf(a).compareTo(_stockOf(b)));

    return RefreshIndicator(
      onRefresh: _loadProducts,
      child: ListView.builder(
        padding: EdgeInsets.all(16.w),
        itemCount: products.length,
        itemBuilder: (_, i) => _buildProductTile(products[i]),
      ),
    );
  }

  Widget _buildProductTile(Map<String, dynamic> product) {
    final stock = _stockOf(product);
    final stockLevel =
        StockLevelExtension.fromQuantity(stock, _lowStockThreshold);
    final isLow = stock <= _lowStockThreshold && stock > 0;
    final isOut = stock == 0;
    String imageUrl = (product['thumbnail_url'] ?? product['image_url'] ?? '')
        .toString();
    if (imageUrl.isEmpty) {
      final images = product['images'];
      if (images is List && images.isNotEmpty) {
        final first = images.first;
        if (first is String) imageUrl = first;
        if (first is Map) {
          imageUrl = (first['url'] ?? first['src'] ?? '').toString();
        }
      }
    }
    final name =
        (product['name_ar'] ?? product['name'] ?? 'منتج غير مسمى').toString();

    return Container(
      margin: EdgeInsets.only(bottom: 10.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(
          color: isOut
              ? AppColors.error500.withValues(alpha: 0.4)
              : isLow
                  ? const Color(0xFFF59E0B).withValues(alpha: 0.4)
                  : AppColors.neutral200,
          width: (isOut || isLow) ? 1.5 : 1.0,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(14.w),
        child: Row(
          children: [
            // Product image
            ClipRRect(
              borderRadius: BorderRadius.circular(10.r),
              child: imageUrl.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: imageUrl,
                      width: 52,
                      height: 52,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => _placeholderImage(),
                    )
                  : _placeholderImage(),
            ),
            SizedBox(width: 12.w),

            // Name + stock label
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: GoogleFonts.cairo(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.neutral900,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 4.h),
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 8.w, vertical: 2.h),
                        decoration: BoxDecoration(
                          color: _stockColor(stock).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6.r),
                        ),
                        child: Text(
                          stockLevel.arabicLabel,
                          style: GoogleFonts.cairo(
                            fontSize: 10.sp,
                            color: _stockColor(stock),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(width: 12.w),

            // Stock count + edit
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$stock',
                  style: GoogleFonts.cairo(
                    fontSize: 26.sp,
                    fontWeight: FontWeight.w900,
                    color: _stockColor(stock),
                  ),
                ),
                Text(
                  'قطعة',
                  style: GoogleFonts.cairo(
                    fontSize: 10.sp,
                    color: AppColors.neutral400,
                  ),
                ),
                SizedBox(height: 4.h),
                GestureDetector(
                  onTap: () => _openQuickEdit(product),
                  child: Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                    decoration: BoxDecoration(
                      color: AppColors.primary50,
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Text(
                      'تحديث',
                      style: GoogleFonts.cairo(
                        fontSize: 11.sp,
                        color: AppColors.primaryColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholderImage() => Container(
        width: 52,
        height: 52,
        color: AppColors.neutral100,
        child: const Icon(Icons.inventory_2_outlined,
            color: AppColors.neutral400, size: 28),
      );

  Widget _buildError() => Center(
        child: Padding(
          padding: EdgeInsets.all(24.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline,
                  size: 56, color: AppColors.error500),
              SizedBox(height: 16.h),
              Text(
                'فشل تحميل المنتجات',
                style: GoogleFonts.cairo(
                    fontSize: 16.sp, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8.h),
              Text(
                _error ?? '',
                style: GoogleFonts.cairo(
                    fontSize: 12.sp, color: AppColors.neutral500),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 20.h),
              ElevatedButton.icon(
                onPressed: _loadProducts,
                icon: const Icon(Icons.refresh),
                label: Text('إعادة المحاولة', style: GoogleFonts.cairo()),
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryColor),
              ),
            ],
          ),
        ),
      );
}
