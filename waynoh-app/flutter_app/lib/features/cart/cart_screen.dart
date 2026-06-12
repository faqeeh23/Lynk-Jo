import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:heroicons/heroicons.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../core/providers/cart_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../shared/widgets/empty_state.dart';
import 'widgets/cart_store_card.dart';
import 'widgets/cart_summary_bar.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartState = ref.watch(cartProvider);
    final storeSections = cartState.storeCarts.values.toList();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.backgroundColor,
        appBar: AppBar(
          backgroundColor: Theme.of(context).colorScheme.surface,
          elevation: 0,
          centerTitle: true,
          leading: IconButton(
            icon: const HeroIcon(HeroIcons.arrowRight),
            onPressed: () => context.pop(),
          ),
          title: Text(
            'السلة',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                ),
          ),
          actions: [
            if (storeSections.isNotEmpty)
              TextButton(
                onPressed: () => _showClearCartDialog(context, ref),
                child: Text(
                  'حذف الكل',
                  style: AppTextStyles.labelMedium(color: AppColors.errorColor)
                      .copyWith(fontSize: 13.sp),
                ),
              ),
          ],
        ),
        body: cartState.isEmpty
            ? _buildEmptyCart(context)
            : Column(
                children: [
                  // Store Sections List
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                      itemCount: storeSections.length,
                      separatorBuilder: (_, __) => SizedBox(height: 16.h),
                      itemBuilder: (context, index) {
                        return CartStoreCard(
                          section: storeSections[index],
                        );
                      },
                    ),
                  ),

                  // Summary Bar
                  CartSummaryBar(
                    totalItems: cartState.totalItemCount,
                    subtotal: cartState.subtotal,
                    deliveryFees: cartState.totalDeliveryFees,
                    grandTotal: cartState.grandTotal,
                    onCheckout: () => _handleCheckout(context, ref),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildEmptyCart(BuildContext context) {
    return EmptyStateWidget(
      title: 'السلة فارغة',
      subtitle: 'ابدأ بإضافة منتجاتك المفضلة',
      icon: HeroIcons.shoppingCart,
      onAction: () => context.go('/'),
      actionText: 'تصفح المنتجات',
    );
  }

  void _showClearCartDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24.r),
          ),
          title: Text(
            'حذف السلة',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          content: Text(
            'هل أنت متأكد من حذف جميع المنتجات من السلة؟',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'إلغاء',
                style: AppTextStyles.labelMedium(color: AppColors.neutral600),
              ),
            ),
            TextButton(
              onPressed: () {
                ref.read(cartProvider.notifier).clearAll();
                Navigator.pop(context);
              },
              child: Text(
                'حذف',
                style: AppTextStyles.labelMedium(color: AppColors.errorColor),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleCheckout(BuildContext context, WidgetRef ref) {
    context.push('/checkout');
  }
}
