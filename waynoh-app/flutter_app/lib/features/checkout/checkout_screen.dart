import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import '../../core/models/order_model.dart';
import '../../core/models/shop_delivery_fees.dart';
import '../../core/models/address_model.dart';
import '../../core/providers/cart_provider.dart';
import '../../core/providers/addresses_provider.dart';
import '../../core/providers/api_providers.dart';
import '../../core/services/delivery_fees_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/haptics.dart';
import '../../core/utils/uuid_generator.dart';
import '../../core/models/coupon_model.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../core/services/analytics_service.dart';
import '../../core/services/app_rating_service.dart';

class CheckoutScreen extends HookConsumerWidget {
  const CheckoutScreen({super.key});

  void _showOrderSummaryDialog(
    BuildContext context, {
    required List<Map<String, dynamic>> successfulOrders,
    required List<Map<String, dynamic>> failedStores,
  }) {
    final bool hasSuccess = successfulOrders.isNotEmpty;
    final bool hasFailure = failedStores.isNotEmpty;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Row(
            children: [
              Icon(
                hasSuccess ? Icons.check_circle : Icons.error_outline,
                color: hasSuccess ? Colors.green : AppColors.errorColor,
                size: 32,
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Text(
                  hasSuccess && !hasFailure
                      ? 'تم إنشاء الطلبات بنجاح!'
                      : hasSuccess && hasFailure
                          ? 'بعض الطلبات نجحت'
                          : 'فشل إنشاء الطلبات',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.w700,
                    fontSize: 16.sp,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Successful orders
                if (successfulOrders.isNotEmpty) ...[
                  Text(
                    '✅ نجح ${successfulOrders.length} طلب:',
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.w600,
                      color: Colors.green,
                      fontSize: 14.sp,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  ...successfulOrders.map((order) => Padding(
                        padding: EdgeInsets.only(right: 16.w, bottom: 4.h),
                        child: Text(
                          '• ${order['storeName']} (${order['itemCount']} منتج)',
                          style: GoogleFonts.cairo(fontSize: 13.sp),
                        ),
                      )),
                ],

                // Failed stores
                if (failedStores.isNotEmpty) ...[
                  if (successfulOrders.isNotEmpty) SizedBox(height: 16.h),
                  Text(
                    '❌ فشل ${failedStores.length} طلب:',
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.w600,
                      color: AppColors.errorColor,
                      fontSize: 14.sp,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  ...failedStores.map((failed) => Padding(
                        padding: EdgeInsets.only(right: 16.w, bottom: 4.h),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '• ${failed['storeName']}',
                              style: GoogleFonts.cairo(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '  ${failed['error']}',
                              style: GoogleFonts.cairo(
                                fontSize: 11.sp,
                                color: AppColors.neutral600,
                              ),
                            ),
                          ],
                        ),
                      )),
                ],
              ],
            ),
          ),
          actions: [
            if (failedStores.isNotEmpty)
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                  // Retry - stay on checkout screen
                },
                child: Text(
                  'إعادة المحاولة',
                  style: GoogleFonts.cairo(
                    color: AppColors.neutral600,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            if (successfulOrders.isNotEmpty)
              TextButton(
                onPressed: () {
                  context.go('/orders');
                },
                child: Text(
                  'عرض طلباتي',
                  style: GoogleFonts.cairo(
                    color: AppColors.primaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ElevatedButton(
              onPressed: () {
                context.go('/');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryColor,
              ),
              child: Text(
                hasSuccess ? 'العودة للرئيسية' : 'حسناً',
                style: GoogleFonts.cairo(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddressPicker(
    BuildContext context,
    WidgetRef ref,
    TextEditingController fullNameController,
    TextEditingController phoneController,
    ValueNotifier<String?> selectedGovernorate,
    TextEditingController addressController,
  ) {
    final addressesAsync = ref.read(savedAddressesProvider);

    addressesAsync.when(
      data: (addresses) {
        if (addresses.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'لا توجد عناوين محفوظة. أضف عنواناً من صفحة الملف الشخصي',
                style: GoogleFonts.cairo(),
              ),
              action: SnackBarAction(
                label: 'إضافة',
                onPressed: () => context.push('/saved-addresses'),
              ),
            ),
          );
          return;
        }

        showModalBottomSheet(
          context: context,
          builder: (context) => Directionality(
            textDirection: TextDirection.rtl,
            child: Container(
              padding: EdgeInsets.all(20.w),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'اختر عنوان التوصيل',
                    style: GoogleFonts.cairo(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 16.h),
                  ...addresses.map((address) {
                    return InkWell(
                      onTap: () {
                        fullNameController.text = address.fullName;
                        phoneController.text = address.phoneNumber;
                        selectedGovernorate.value = address.governorate;
                        addressController.text = address.detailedAddress;
                        Navigator.pop(context);
                      },
                      child: Container(
                        padding: EdgeInsets.all(12.w),
                        margin: EdgeInsets.only(bottom: 8.h),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.neutral200),
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.location_on,
                              color: address.isDefault
                                  ? AppColors.primaryColor
                                  : AppColors.neutral600,
                            ),
                            SizedBox(width: 12.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        address.label,
                                        style: GoogleFonts.cairo(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      if (address.isDefault) ...[
                                        SizedBox(width: 8.w),
                                        Container(
                                          padding: EdgeInsets.symmetric(
                                              horizontal: 6.w, vertical: 2.h),
                                          decoration: BoxDecoration(
                                            color: AppColors.primaryColor
                                                .withValues(alpha: 0.1),
                                            borderRadius:
                                                BorderRadius.circular(4.r),
                                          ),
                                          child: Text(
                                            'افتراضي',
                                            style: GoogleFonts.cairo(
                                              fontSize: 10.sp,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.primaryColor,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  SizedBox(height: 4.h),
                                  Text(
                                    address.shortAddress,
                                    style: GoogleFonts.cairo(
                                      fontSize: 13.sp,
                                      color: AppColors.neutral600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        );
      },
      loading: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('جاري تحميل العناوين...', style: GoogleFonts.cairo()),
          ),
        );
      },
      error: (_, __) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('حدث خطأ في تحميل العناوين', style: GoogleFonts.cairo()),
            backgroundColor: AppColors.errorColor,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartState = ref.watch(cartProvider);
    final formKey = useMemoized(() => GlobalKey<FormState>());

    // Form fields
    final fullNameController = useTextEditingController();
    final phoneController = useTextEditingController();
    final addressController = useTextEditingController();
    final notesController = useTextEditingController();
    final selectedGovernorate = useState<String?>('عمان');
    final isLoading = useState(false);

    // Coupon state
    final couponController = useTextEditingController();
    final couponResult = useState<CouponValidationResult?>(null);
    final isCouponLoading = useState(false);

    // Delivery fees per store
    final deliveryFeesMap = useState<Map<String, ShopDeliveryFees>>({});

    // Idempotency key - generated once when screen is created
    final idempotencyKey = useState<String?>(null);
    useEffect(() {
      idempotencyKey.value = UuidGenerator.generate();
      return null;
    }, []);

    // Auto-fill with default address
    useEffect(() {
      Future<void> loadDefaultAddress() async {
        final addressesAsync = ref.read(savedAddressesProvider);
        addressesAsync.whenData((addresses) {
          final defaultAddress = addresses.cast<SavedAddress?>().firstWhere(
                (addr) => addr?.isDefault ?? false,
                orElse: () => null,
              );

          if (defaultAddress != null) {
            fullNameController.text = defaultAddress.fullName;
            phoneController.text = defaultAddress.phoneNumber;
            selectedGovernorate.value = defaultAddress.governorate;
            addressController.text = defaultAddress.detailedAddress;
          }
        });
      }

      loadDefaultAddress();
      return null;
    }, []);

    // Fetch delivery fees for all stores in cart
    useEffect(() {
      Future<void> fetchDeliveryFees() async {
        final fees = <String, ShopDeliveryFees>{};
        for (var storeCart in cartState.storeCarts.values) {
          try {
            final storeFees = await ref
                .read(deliveryFeesServiceProvider)
                .getShopDeliveryFees(storeCart.storeId);
            fees[storeCart.storeId] = storeFees;
          } catch (e) {
            // Use default fees if fetch fails
            fees[storeCart.storeId] = ShopDeliveryFees(
              shopId: storeCart.storeId,
              fees: {},
              defaultFee: 3.0,
            );
          }
        }
        deliveryFeesMap.value = fees;
      }

      if (cartState.storeCarts.isNotEmpty) {
        fetchDeliveryFees();
      }
      return null;
    }, [cartState.storeCarts.length]);

    // Jordan governorates
    final governorates = [
      'عمان',
      'إربد',
      'الزرقاء',
      'العقبة',
      'المفرق',
      'جرش',
      'عجلون',
      'الكرك',
      'مادبا',
      'البلقاء',
      'الطفيلة',
      'معان',
    ];

    Future<void> placeOrders() async {
      // ── Debounce: prevent duplicate taps ──
      if (isLoading.value) return;
      isLoading.value = true;

      if (!formKey.currentState!.validate()) {
        isLoading.value = false;
        return;
      }

      if (cartState.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'السلة فارغة',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: AppColors.errorColor,
          ),
        );
        return;
      }

      AppHaptics.mediumImpact();

      try {
        final shippingDetails = ShippingDetails(
          fullName: fullNameController.text.trim(),
          phoneNumber: phoneController.text.trim(),
          governorate: selectedGovernorate.value!,
          detailedAddress: addressController.text.trim(),
        );

        // Track results per store
        final successfulOrders = <Map<String, dynamic>>[];
        final failedStores = <Map<String, dynamic>>[];

        // Create separate order for each store
        for (var storeCart in cartState.storeCarts.values) {
          try {
            final orderItems = storeCart.items.map((cartItem) {
              return OrderItem(
                productId: cartItem.product.id,
                name: cartItem.product.nameAr.isNotEmpty
                    ? cartItem.product.nameAr
                    : (cartItem.product.nameEn?.isNotEmpty == true
                        ? cartItem.product.nameEn!
                        : 'Product'),
                price: cartItem.product.price, // Price at order time
                quantity: cartItem.quantity,
                color: cartItem.selectedColor,
                size: cartItem.selectedSize,
                image: cartItem.product.imageUrl,
              );
            }).toList();

            final ordersApi = ref.read(ordersApiProvider);

            // Apply coupon discount if valid
            double orderTotal = storeCart.total;
            String? appliedCouponCode;
            if (couponResult.value != null &&
                couponResult.value!.valid &&
                couponResult.value!.discount != null) {
              orderTotal = orderTotal - couponResult.value!.discount!;
              if (orderTotal < 0) orderTotal = 0;
              appliedCouponCode = couponController.text.trim();
            }

            final result = await ordersApi.createOrder(
              shopId: storeCart.storeId,
              items: orderItems,
              totalPrice: orderTotal,
              shippingDetails: shippingDetails,
              notes: notesController.text.trim().isEmpty
                  ? null
                  : notesController.text.trim(),
              idempotencyKey: idempotencyKey.value,
              couponCode: appliedCouponCode,
              discountAmount: appliedCouponCode != null
                  ? couponResult.value?.discount
                  : null,
            );

            if (result['success'] == true && result['order_id'] != null) {
              successfulOrders.add({
                'orderId': result['order_id'] as String,
                'storeId': storeCart.storeId,
                'storeName': storeCart.storeName,
                'itemCount': storeCart.items.length,
              });

              // Track purchase analytics
              ref.read(analyticsProvider).logPurchase(
                    orderId: result['order_id'] as String,
                    total: orderTotal,
                    itemCount: storeCart.items.length,
                  );

              // Mark coupon as used after successful order
              if (appliedCouponCode != null && appliedCouponCode.isNotEmpty) {
                try {
                  final couponsApi = ref.read(couponsApiProvider);
                  await couponsApi.useCoupon(appliedCouponCode);
                } catch (_) {
                  // Non-critical: coupon use tracking failed but order succeeded
                }
              }
            } else {
              String rawError =
                  result['detail'] ?? result['message'] ?? 'خطأ غير معروف';
              // Clean up stock error messages
              if (rawError.contains('غير متوفر بالكمية المطلوبة')) {
                rawError =
                    'عذراً، بعض المنتجات غير متوفرة بالكمية المطلوبة';
              } else if (rawError.contains('المنتج') &&
                  rawError.contains('غير موجود')) {
                rawError = 'عذراً، بعض المنتجات غير متوفرة حالياً';
              }
              failedStores.add({
                'storeId': storeCart.storeId,
                'storeName': storeCart.storeName,
                'error': rawError,
              });
            }
          } catch (e) {
            failedStores.add({
              'storeId': storeCart.storeId,
              'storeName': storeCart.storeName,
              'error': e.toString(),
            });
          }
        }

        isLoading.value = false;

        // Remove only successful orders from cart
        if (successfulOrders.isNotEmpty) {
          for (var order in successfulOrders) {
            ref
                .read(cartProvider.notifier)
                .removeStore(order['storeId'] as String);
          }
        }

        // Show detailed summary dialog
        if (context.mounted) {
          _showOrderSummaryDialog(
            context,
            successfulOrders: successfulOrders,
            failedStores: failedStores,
          );

          // Prompt for app rating after first successful order
          if (successfulOrders.isNotEmpty) {
            ref.read(appRatingServiceProvider).maybeRequestReview();
          }
        }
      } catch (e) {
        isLoading.value = false;
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'حدث خطأ غير متوقع. الرجاء المحاولة مرة أخرى',
                style: GoogleFonts.cairo(),
              ),
              backgroundColor: AppColors.errorColor,
            ),
          );
        }
      }
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.backgroundColor,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new,
                color: AppColors.neutral900),
            onPressed: () => context.pop(),
          ),
          title: Text(
            'إتمام الطلب',
            style: GoogleFonts.cairo(
              fontSize: 18.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.neutral900,
              letterSpacing: -0.2,
            ),
          ),
        ),
        body: Form(
          key: formKey,
          child: ListView(
            padding: EdgeInsets.all(20.w),
            children: [
              // Cart Summary (products only)
              Container(
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ملخص الطلب',
                      style: GoogleFonts.cairo(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 12.h),
                    // Store totals (products only)
                    ...cartState.storeCarts.values.map((store) {
                      return Padding(
                        padding: EdgeInsets.only(bottom: 8.h),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              store.storeName,
                              style: GoogleFonts.cairo(
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${store.total.toStringAsFixed(2)} د.ا',
                              style: GoogleFonts.cairo(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    const Divider(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'مجموع المنتجات',
                          style: GoogleFonts.cairo(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${cartState.grandTotal.toStringAsFixed(2)} د.ا',
                          style: GoogleFonts.cairo(
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              SizedBox(height: 20.h),

              // Shipping Details
              Container(
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            'معلومات الشحن',
                            style: GoogleFonts.cairo(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        SizedBox(width: 4.w),
                        Flexible(
                          child: TextButton.icon(
                            onPressed: () => _showAddressPicker(
                                context,
                                ref,
                                fullNameController,
                                phoneController,
                                selectedGovernorate,
                                addressController),
                            icon: const Icon(Icons.location_on, size: 18),
                            label: Text(
                              'اختيار من العناوين المحفوظة',
                              style: GoogleFonts.cairo(fontSize: 12.sp),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 16.h),

                    // Full Name
                    TextFormField(
                      controller: fullNameController,
                      decoration: InputDecoration(
                        labelText: 'الاسم الكامل',
                        hintText: 'أدخل اسمك الكامل',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        prefixIcon: const Icon(Icons.person_outline),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'الرجاء إدخال الاسم';
                        }
                        return null;
                      },
                    ),

                    SizedBox(height: 16.h),

                    // Phone
                    TextFormField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: 'رقم الهاتف',
                        hintText: '07XXXXXXXX',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        prefixIcon: const Icon(Icons.phone_outlined),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'الرجاء إدخال رقم الهاتف';
                        }
                        if (!RegExp(r'^07[7-9]\d{7}$').hasMatch(value.trim())) {
                          return 'رقم هاتف غير صحيح';
                        }
                        return null;
                      },
                    ),

                    SizedBox(height: 16.h),

                    // Governorate
                    DropdownButtonFormField<String>(
                      key: ValueKey('gov_${selectedGovernorate.value}'),
                      initialValue: selectedGovernorate.value,
                      decoration: InputDecoration(
                        labelText: 'المحافظة',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        prefixIcon: const Icon(Icons.location_city_outlined),
                      ),
                      items: governorates.map((gov) {
                        return DropdownMenuItem(
                          value: gov,
                          child: Text(gov, style: GoogleFonts.cairo()),
                        );
                      }).toList(),
                      onChanged: (value) => selectedGovernorate.value = value,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'الرجاء اختيار المحافظة';
                        }
                        return null;
                      },
                    ),

                    SizedBox(height: 16.h),

                    // Delivery fee & total (appears right after governorate)
                    Builder(
                      builder: (context) {
                        final totalDeliveryFees =
                            cartState.storeCarts.values.fold<double>(
                          0.0,
                          (sum, store) {
                            final fee = deliveryFeesMap.value[store.storeId]
                                    ?.getFeeForGovernorate(
                                        selectedGovernorate.value ?? 'عمان') ??
                                3.0;
                            return sum + fee;
                          },
                        );
                        final grandTotal =
                            cartState.grandTotal + totalDeliveryFees;

                        return Container(
                          padding: EdgeInsets.all(14.w),
                          decoration: BoxDecoration(
                            color: AppColors.primary500.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(12.r),
                            border: Border.all(
                              color:
                                  AppColors.primary500.withValues(alpha: 0.15),
                            ),
                          ),
                          child: Column(
                            children: [
                              // Per-store delivery fees
                              ...cartState.storeCarts.values.map((store) {
                                final fee = deliveryFeesMap.value[store.storeId]
                                        ?.getFeeForGovernorate(
                                            selectedGovernorate.value ??
                                                'عمان') ??
                                    3.0;
                                return Padding(
                                  padding: EdgeInsets.only(bottom: 6.h),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'توصيل ${store.storeName}',
                                        style: GoogleFonts.cairo(
                                          fontSize: 13.sp,
                                          color: AppColors.neutral600,
                                        ),
                                      ),
                                      Text(
                                        '${fee.toStringAsFixed(2)} د.ا',
                                        style: GoogleFonts.cairo(
                                          fontSize: 13.sp,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.neutral700,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                              if (cartState.storeCarts.length > 1) ...[
                                const Divider(height: 12),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'إجمالي التوصيل',
                                      style: GoogleFonts.cairo(
                                        fontSize: 13.sp,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.neutral700,
                                      ),
                                    ),
                                    Text(
                                      '${totalDeliveryFees.toStringAsFixed(2)} د.ا',
                                      style: GoogleFonts.cairo(
                                        fontSize: 13.sp,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primary600,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                              const Divider(height: 16),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'الإجمالي النهائي',
                                    style: GoogleFonts.cairo(
                                      fontSize: 15.sp,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    '${grandTotal.toStringAsFixed(2)} د.ا',
                                    style: GoogleFonts.cairo(
                                      fontSize: 17.sp,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.primaryColor,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),

                    SizedBox(height: 16.h),

                    // Address
                    TextFormField(
                      controller: addressController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'العنوان التفصيلي',
                        hintText: 'المنطقة، الشارع، رقم البناية...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        prefixIcon: const Icon(Icons.location_on_outlined),
                        alignLabelWithHint: true,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'الرجاء إدخال العنوان';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),

              SizedBox(height: 20.h),

              // Notes (Optional)
              Container(
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ملاحظات (اختياري)',
                      style: GoogleFonts.cairo(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 12.h),
                    TextFormField(
                      controller: notesController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'أضف أي ملاحظات للمتجر...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 20.h),

              // Coupon Code Input
              Container(
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'كوبون خصم',
                      style: GoogleFonts.cairo(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 12.h),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: couponController,
                            textCapitalization: TextCapitalization.characters,
                            textAlign: TextAlign.center,
                            decoration: InputDecoration(
                              hintText: 'أدخل كود الكوبون',
                              hintStyle: GoogleFonts.cairo(
                                  color: AppColors.neutral400),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                              contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12.w, vertical: 14.h),
                            ),
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2,
                            ),
                          ),
                        ),
                        SizedBox(width: 10.w),
                        SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            onPressed: isCouponLoading.value
                                ? null
                                : () async {
                                    final code = couponController.text.trim();
                                    if (code.isEmpty) return;
                                    if (cartState.storeCarts.isEmpty) return;

                                    isCouponLoading.value = true;
                                    final api = ref.read(couponsApiProvider);
                                    final storeId = cartState
                                        .storeCarts.values.first.storeId;
                                    final result = await api.validateCoupon(
                                      code: code,
                                      storeId: storeId,
                                      orderTotal: cartState
                                          .storeCarts.values.first.total,
                                    );
                                    isCouponLoading.value = false;
                                    couponResult.value = result;

                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(result.message,
                                              style: GoogleFonts.cairo()),
                                          backgroundColor: result.valid
                                              ? AppColors.success500
                                              : AppColors.error500,
                                        ),
                                      );
                                    }
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary500,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                              elevation: 0,
                            ),
                            child: isCouponLoading.value
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2, color: Colors.white),
                                  )
                                : Text('تطبيق',
                                    style: GoogleFonts.cairo(
                                        fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ],
                    ),
                    // Show applied coupon
                    if (couponResult.value != null &&
                        couponResult.value!.valid) ...[
                      SizedBox(height: 10.h),
                      Container(
                        padding: EdgeInsets.all(10.w),
                        decoration: BoxDecoration(
                          color: AppColors.success500.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle,
                                color: AppColors.success500, size: 18),
                            SizedBox(width: 8.w),
                            Expanded(
                              child: Text(
                                'خصم ${couponResult.value!.discount} د.أ بكوبون ${couponResult.value!.code}',
                                style: GoogleFonts.cairo(
                                  fontSize: 13.sp,
                                  color: AppColors.success500,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                couponResult.value = null;
                                couponController.clear();
                              },
                              child: const Icon(Icons.close,
                                  size: 18, color: AppColors.neutral400),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              SizedBox(
                  height: 100.h + MediaQuery.of(context).viewInsets.bottom),
            ],
          ),
        ),
        bottomSheet: Container(
          padding: EdgeInsets.all(20.w),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 16,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: isLoading.value ? null : placeOrders,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16.r),
                  ),
                ),
                child: isLoading.value
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : Text(
                        'تأكيد الطلب',
                        style: GoogleFonts.cairo(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
