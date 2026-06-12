import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../core/models/cart_models.dart';
import '../../../core/providers/cart_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/utils/currency_formatter.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class CartItemTile extends ConsumerWidget {
  final CartItem item;
  final String storeId;

  const CartItemTile({
    super.key,
    required this.item,
    required this.storeId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final product = item.product;

    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColors.neutral100),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Product Image
          ClipRRect(
            borderRadius: BorderRadius.circular(8.r),
            child: CachedNetworkImage(
              imageUrl: product.displayImage,
              width: 70,
              height: 70,
              fit: BoxFit.cover,
              placeholder: (context, url) => Container(
                color: AppColors.neutral100,
                child: const Center(
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
              errorWidget: (context, url, error) => Container(
                color: AppColors.neutral100,
                child: const Icon(Icons.broken_image, color: Colors.grey),
              ),
            ),
          ),

          SizedBox(width: 12.w),

          // Product Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Product Name
                Text(
                  product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.cairo(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.neutral900,
                    height: 1.3,
                  ),
                ),

                SizedBox(height: 4.h),

                // Selected options
                if (item.selectedSize != null || item.selectedColor != null)
                  Padding(
                    padding: EdgeInsets.only(bottom: 4.h),
                    child: Text(
                      [
                        if (item.selectedSize != null)
                          'المقاس: ${item.selectedSize}',
                        if (item.selectedColor != null)
                          'اللون: ${item.selectedColor}',
                      ].join(' • '),
                      style: GoogleFonts.cairo(
                        fontSize: 11.sp,
                        color: AppColors.neutral500,
                      ),
                    ),
                  ),

                SizedBox(height: 8.h),

                // Price and Quantity Controls
                Row(
                  children: [
                    // Price
                    Text(
                      CurrencyFormatter.formatJOD(product.discountedPrice),
                      style: GoogleFonts.cairo(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primaryColor,
                      ),
                    ),

                    const Spacer(),

                    // Quantity Controls
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.neutral50,
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Decrement Button
                          _QuantityButton(
                            icon: HeroIcons.minus,
                            onTap: () {
                              AppHaptics.lightImpact();
                              ref.read(cartProvider.notifier).decrementQuantity(
                                    storeId,
                                    product.id,
                                  );
                            },
                          ),

                          // Quantity Display
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 12.w),
                            child: Text(
                              '${item.quantity}',
                              style: GoogleFonts.cairo(
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w700,
                                color: AppColors.neutral900,
                              ),
                            ),
                          ),

                          // Increment Button
                          _QuantityButton(
                            icon: HeroIcons.plus,
                            onTap: () {
                              AppHaptics.lightImpact();
                              ref.read(cartProvider.notifier).incrementQuantity(
                                    storeId,
                                    product.id,
                                  );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          SizedBox(width: 8.w),

          // Remove Button
          GestureDetector(
            onTap: () {
              AppHaptics.lightImpact();
              ref
                  .read(cartProvider.notifier)
                  .removeFromCart(storeId, product.id);
            },
            child: Container(
              padding: EdgeInsets.all(6.w),
              decoration: BoxDecoration(
                color: AppColors.errorColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6.r),
              ),
              child: const HeroIcon(
                HeroIcons.trash,
                size: 18,
                color: AppColors.errorColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuantityButton extends StatelessWidget {
  final HeroIcons icon;
  final VoidCallback onTap;

  const _QuantityButton({
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(6.w),
        child: HeroIcon(
          icon,
          size: 16,
          color: AppColors.neutral600,
        ),
      ),
    );
  }
}
