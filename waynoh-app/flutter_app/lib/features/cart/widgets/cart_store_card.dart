import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import '../../../core/models/cart_models.dart';
import '../../../core/theme/app_colors.dart';
import 'cart_item_tile.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class CartStoreCard extends StatelessWidget {
  final CartStoreSection section;

  const CartStoreCard({
    super.key,
    required this.section,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Store Header
          Container(
            padding: EdgeInsets.all(16.w),
            decoration: BoxDecoration(
              color: AppColors.primary50.withValues(alpha: 0.3),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
            ),
            child: Row(
              children: [
                // Store Logo
                if (section.storeLogo != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8.r),
                    child: CachedNetworkImage(
                      imageUrl: section.storeLogo!,
                      width: 40,
                      height: 40,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        color: AppColors.neutral100,
                      ),
                      errorWidget: (context, url, error) => Container(
                        color: AppColors.neutral100,
                        child: const Icon(Icons.store,
                            color: Colors.grey, size: 20),
                      ),
                    ),
                  ),

                SizedBox(width: 12.w),

                // Store Name
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        section.storeName,
                        style: GoogleFonts.cairo(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w700,
                          color: AppColors.neutral900,
                        ),
                      ),
                      Text(
                        '${section.itemCount} منتج',
                        style: GoogleFonts.cairo(
                          fontSize: 12.sp,
                          color: AppColors.neutral500,
                        ),
                      ),
                    ],
                  ),
                ),

                // Store Icon
                const HeroIcon(
                  HeroIcons.buildingStorefront,
                  size: 20,
                  color: AppColors.primaryColor,
                ),
              ],
            ),
          ),

          // Items List
          Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              children: section.items
                  .map((item) => CartItemTile(
                        item: item,
                        storeId: section.storeId,
                      ))
                  .toList(),
            ),
          ),

          // Store Summary
          Container(
            padding: EdgeInsets.all(16.w),
            decoration: const BoxDecoration(
              color: AppColors.neutral50,
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(20),
              ),
            ),
            child: Column(
              children: [
                // Subtotal
                _SummaryRow(
                  label: 'المجموع الفرعي',
                  value: '${section.subtotal.toStringAsFixed(2)} د.ا',
                  isRegular: true,
                ),

                SizedBox(height: 8.h),

                // Delivery Fee
                _SummaryRow(
                  label: 'رسوم التوصيل',
                  value: '${section.deliveryFee.toStringAsFixed(2)} د.ا',
                  isRegular: true,
                ),

                const Divider(height: 24),

                // Total
                _SummaryRow(
                  label: 'الإجمالي',
                  value: '${section.total.toStringAsFixed(2)} د.ا',
                  isRegular: false,
                  isBold: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isRegular;
  final bool isBold;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.isRegular = false,
    this.isBold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.cairo(
            fontSize: isRegular ? 13 : 15,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
            color: isRegular ? AppColors.neutral600 : AppColors.neutral900,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.cairo(
            fontSize: isRegular ? 13 : 16,
            fontWeight: isBold ? FontWeight.w900 : FontWeight.w600,
            color: isBold ? AppColors.primaryColor : AppColors.neutral900,
          ),
        ),
      ],
    );
  }
}
