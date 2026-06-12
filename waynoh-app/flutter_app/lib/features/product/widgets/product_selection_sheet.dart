import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart' hide Store;
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../core/models/product_model.dart';
import '../../../core/models/store_model.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/providers/cart_provider.dart';
import '../../../core/providers/auth_state_provider.dart';
import '../../../core/services/analytics_service.dart';

class ProductSelectionSheet extends HookConsumerWidget {
  final Map<String, dynamic> product;
  final Map<String, dynamic> store;
  final List<String> images;

  const ProductSelectionSheet({
    super.key,
    required this.product,
    required this.store,
    required this.images,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // --- State ---
    final selectedColor = useState<String?>(null);
    final selectedSize = useState<String?>(null);
    final quantity = useState(1);

    // Initialize defaults
    useEffect(() {
      if ((product['colors_list'] as List).isNotEmpty) {
        selectedColor.value = product['colors_list'][0];
      }
      if ((product['sizes_list'] as List).isNotEmpty) {
        selectedSize.value = product['sizes_list'][0];
      }
      return null;
    }, []);

    final price = (product['price'] ?? 0).toDouble();
    final discountPercent = (product['discount_percent'] ?? 0).toDouble();
    final discountedPrice = price * (1 - discountPercent / 100);
    final productName = product['name_ar'] ?? product['name'] ?? '';

    void addToCart() async {
      AppHaptics.mediumImpact();

      // Check if user is logged in
      final authState = ref.read(authStateProvider);
      final isLoggedIn = authState.value != null;

      if (!isLoggedIn) {
        Navigator.pop(context); // Close sheet
        // Show login required dialog
        showDialog(
          context: context,
          builder: (context) => Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16.r),
              ),
              title: Row(
                children: [
                  const Icon(Icons.login, color: AppColors.primary500),
                  SizedBox(width: 8.w),
                  Text(
                    'تسجيل الدخول مطلوب',
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              content: Text(
                'يجب تسجيل الدخول لإضافة المنتجات إلى السلة',
                style: GoogleFonts.cairo(),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    'إلغاء',
                    style: GoogleFonts.cairo(
                      color: AppColors.neutral500,
                    ),
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    context.push('/login');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary500,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                  ),
                  child: Text(
                    'تسجيل الدخول',
                    style: GoogleFonts.cairo(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        return;
      }

      // Convert product map to Product model
      final productModel = Product(
        id: product['id'].toString(),
        nameAr: productName,
        price: price,
        discountPercent: discountPercent,
        imageUrl: images.isNotEmpty ? images[0] : null,
        shopId: product['shop_id']?.toString() ?? '',
      );

      // Convert store map to Store model
      final storeModel = Store(
        id: store['id'].toString(),
        name: store['name_ar'] ?? store['name'] ?? 'متجر',
        logoUrl: store['logoUrl'] ?? store['logo'],
      );

      final cartNotifier = ref.read(cartProvider.notifier);

      // Check if cart has items from a different store
      if (cartNotifier.hasItemsFromDifferentStore(storeModel.id)) {
        final existingStoreName = cartNotifier.currentStoreName ?? 'متجر آخر';

        final shouldReplace = await showDialog<bool>(
          context: context,
          builder: (ctx) => Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16.r),
              ),
              title: Row(
                children: [
                  const Icon(Icons.shopping_cart_outlined,
                      color: AppColors.primary500),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      'استبدال السلة؟',
                      style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              content: Text(
                'السلة تحتوي على منتجات من "$existingStoreName". هل تريد إزالتها وإضافة منتجات من هذا المتجر؟',
                style: GoogleFonts.cairo(height: 1.6),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(
                    'إلغاء',
                    style: GoogleFonts.cairo(color: AppColors.neutral500),
                  ),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary500,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                  ),
                  child: Text(
                    'استبدال',
                    style: GoogleFonts.cairo(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );

        if (shouldReplace != true) return; // User cancelled

        cartNotifier.replaceCartAndAdd(
          product: productModel,
          store: storeModel,
          selectedSize: selectedSize.value,
          selectedColor: selectedColor.value,
          quantity: quantity.value,
        );
      } else {
        // Same store or empty cart — add normally
        cartNotifier.addToCart(
          product: productModel,
          store: storeModel,
          selectedSize: selectedSize.value,
          selectedColor: selectedColor.value,
          quantity: quantity.value,
        );
      }

      if (!context.mounted) return;
      Navigator.pop(context); // Close sheet

      // Track analytics
      ref.read(analyticsProvider).logAddToCart(
            productId: product['id'].toString(),
            productName: productName,
            price: discountedPrice,
            quantity: quantity.value,
            storeId: store['id']?.toString(),
          );

      // Store router reference BEFORE closing sheet
      final router = GoRouter.of(context);

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 12.w),
              Expanded(
                child: Text(
                  'تمت إضافة الطلب للسلة',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'عرض السلة',
            textColor: Colors.white,
            onPressed: () => router.push('/cart'),
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    }

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Image + Name + Price
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12.r),
                    child: CachedNetworkImage(
                      imageUrl: images.isNotEmpty ? images[0] : '',
                      width: 80,
                      height: 80,
                      fit: BoxFit.cover,
                      errorWidget: (context, url, error) => Container(
                        width: 80,
                        height: 80,
                        color: AppColors.neutral100,
                        child: const Icon(Icons.image_not_supported),
                      ),
                    ),
                  ),
                  SizedBox(width: 16.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          productName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.bold,
                            color: AppColors.neutral900,
                          ),
                        ),
                        SizedBox(height: 8.h),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (price > 0) ...[
                              Text(
                                CurrencyFormatter.formatJOD(discountedPrice),
                                style: GoogleFonts.cairo(
                                  fontSize: 18.sp,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary600,
                                ),
                              ),
                              if (discountPercent > 0) ...[
                                SizedBox(width: 8.w),
                                Padding(
                                  padding: EdgeInsets.only(bottom: 4.h),
                                  child: Text(
                                    CurrencyFormatter.formatJOD(price),
                                    style: GoogleFonts.cairo(
                                      fontSize: 12.sp,
                                      decoration: TextDecoration.lineThrough,
                                      color: AppColors.neutral400,
                                    ),
                                  ),
                                ),
                              ],
                            ] else ...[
                              Text(
                                'اسأل عن السعر',
                                style: GoogleFonts.cairo(
                                  fontSize: 16.sp,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              SizedBox(height: 24.h),

              // Colors
              if ((product['colors_list'] as List).isNotEmpty) ...[
                Text(
                  'الألوان المتاحة',
                  style: GoogleFonts.cairo(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    color: AppColors.neutral800,
                  ),
                ),
                SizedBox(height: 12.h),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children:
                      (product['colors_list'] as List).map<Widget>((colorName) {
                    final isSelected = selectedColor.value == colorName;
                    return GestureDetector(
                      onTap: () => selectedColor.value = colorName,
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: _getColorFromText(colorName),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primary500
                                : AppColors.neutral200,
                            width: isSelected ? 3 : 1,
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: AppColors.primary500
                                        .withValues(alpha: 0.3),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  )
                                ]
                              : null,
                        ),
                        child: isSelected
                            ? Icon(
                                Icons.check,
                                color: _getColorFromText(colorName)
                                            .computeLuminance() >
                                        0.5
                                    ? Colors.black
                                    : Colors.white,
                                size: 18,
                              )
                            : null,
                      ),
                    );
                  }).toList(),
                ),
                SizedBox(height: 24.h),
              ],

              // Sizes
              if ((product['sizes_list'] as List).isNotEmpty) ...[
                Text(
                  'المقاسات المتاحة',
                  style: GoogleFonts.cairo(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    color: AppColors.neutral800,
                  ),
                ),
                SizedBox(height: 12.h),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: (product['sizes_list'] as List).map<Widget>((size) {
                    final isSelected = selectedSize.value == size;
                    return GestureDetector(
                      onTap: () => selectedSize.value = size,
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 56),
                        padding: EdgeInsets.symmetric(
                            horizontal: 16.w, vertical: 10.h),
                        decoration: BoxDecoration(
                          color:
                              isSelected ? AppColors.primary500 : Colors.white,
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primary500
                                : AppColors.neutral200,
                          ),
                        ),
                        child: Text(
                          size.toString(),
                          textAlign: TextAlign.center,
                          style: GoogleFonts.cairo(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? Colors.white
                                : AppColors.neutral700,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                SizedBox(height: 24.h),
              ],

              // Quantity
              Row(
                children: [
                  Text(
                    'الكمية',
                    style: GoogleFonts.cairo(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.bold,
                      color: AppColors.neutral800,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.neutral200),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Row(
                      children: [
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: const BorderRadius.horizontal(
                                right: Radius.circular(12)),
                            onTap: () {
                              if (quantity.value > 1) {
                                AppHaptics.lightImpact();
                                quantity.value--;
                              }
                            },
                            child: Container(
                              width: 40,
                              height: 48,
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.remove,
                                color: AppColors.neutral600,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                        Container(
                          width: 48,
                          height: 48,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            border: Border(
                              left: BorderSide(color: AppColors.neutral200),
                              right: BorderSide(color: AppColors.neutral200),
                            ),
                          ),
                          child: Text(
                            '${quantity.value}',
                            style: GoogleFonts.cairo(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.w700,
                              color: AppColors.neutral900,
                            ),
                          ),
                        ),
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: const BorderRadius.horizontal(
                                left: Radius.circular(12)),
                            onTap: () {
                              AppHaptics.lightImpact();
                              quantity.value++;
                            },
                            child: Container(
                              width: 40,
                              height: 48,
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.add,
                                color: AppColors.primary500,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              SizedBox(height: 32.h),

              // Action Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: addToCart,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary500,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16.r),
                    ),
                    elevation: 4,
                    shadowColor: AppColors.primary500.withValues(alpha: 0.4),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.shopping_bag_outlined,
                          color: Colors.white),
                      SizedBox(width: 8.w),
                      Text(
                        'إضافة للسلة',
                        style: GoogleFonts.cairo(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.bold,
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
    );
  }

  Color _getColorFromText(String colorName) {
    final name = colorName.toLowerCase().trim();
    if (name.contains('أسود') || name.contains('black')) return Colors.black;
    if (name.contains('أبيض') || name.contains('white')) return Colors.white;
    if (name.contains('أحمر') || name.contains('red')) return Colors.red;
    if (name.contains('أزرق') || name.contains('blue')) return Colors.blue;
    if (name.contains('أخضر') || name.contains('green')) return Colors.green;
    if (name.contains('أصفر') || name.contains('yellow')) return Colors.yellow;
    if (name.contains('رمادي') || name.contains('gray')) return Colors.grey;
    if (name.contains('بني') || name.contains('brown')) return Colors.brown;
    if (name.contains('برتقالي') || name.contains('orange')) {
      return Colors.orange;
    }
    if (name.contains('وردي') || name.contains('pink')) return Colors.pink;
    if (name.contains('بنفسجي') || name.contains('purple')) {
      return Colors.purple;
    }
    if (name.contains('بيج') || name.contains('beige')) {
      return const Color(0xFFF5F5DC);
    }
    if (name.contains('كحلي') || name.contains('navy')) {
      return const Color(0xFF000080);
    }
    return AppColors.neutral300;
  }
}
