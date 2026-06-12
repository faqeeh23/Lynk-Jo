import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart' hide Store;
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:heroicons/heroicons.dart';
import '../../core/models/product_model.dart';
import '../../core/providers/api_providers.dart'; // legacy API providers still in use
import '../../core/providers/repository_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/haptics.dart';
import '../../shared/cards/product_card.dart';
import '../../shared/widgets/product_code_badge.dart';
import '../../shared/widgets/photo_gallery_viewer.dart';
import '../../shared/widgets/guest_prompt_widget.dart';
import '../../core/utils/currency_formatter.dart';
import 'widgets/product_selection_sheet.dart';
import '../../core/services/chat_service.dart';
import '../../core/providers/auth_state_provider.dart';
import '../../core/providers/favorites_provider.dart';
import '../../shared/widgets/ux_enhancements.dart';
import '../reviews/review_widgets.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../core/services/analytics_service.dart';
import '../../core/utils/share_helper.dart';
import '../../core/providers/recently_viewed_provider.dart';

class ProductDetailScreen extends HookConsumerWidget {
  final String productId;

  const ProductDetailScreen({super.key, required this.productId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // --- State ---
    final product = useState<Map<String, dynamic>?>(null);
    final store = useState<Map<String, dynamic>?>(null);
    final relatedProducts = useState<List<Product>>([]);
    final isLoading = useState(true);
    final activeImageIndex = useState(0);
    final isDescExpanded = useState(false);
    final isFavorite = ref.watch(isFavoriteProvider(productId));
    final favoritesNotifier = ref.read(favoritesProvider.notifier);
    final chatService = ref.watch(chatServiceProvider);
    final pageController = usePageController();

    // --- Fetch Data ---
    Future<void> fetchData() async {
      try {
        isLoading.value = true;

        final productsApi = ref.read(productsApiProvider);
        final storesApi = ref.read(storesApiProvider);

        // Fetch Product
        final productObj = await productsApi.getProductById(productId);
        final productData = productObj.toJson();

        // UI Compatibility Mapping — use List<String>.from() for type safety
        productData['colors_list'] = productObj.colors != null
            ? List<String>.from(productObj.colors!)
            : null;
        productData['sizes_list'] = productObj.sizes != null
            ? List<String>.from(productObj.sizes!)
            : null;
        // Ensure images is properly typed
        productData['images'] = List<String>.from(productObj.images);

        product.value = productData;

        // Track product view
        ref.read(analyticsProvider).logProductView(
              productId: productId,
              productName: productObj.nameAr,
              storeId: productObj.shopId,
              price: productObj.price,
            );

        // Track in Recently Viewed (persisted locally)
        ref.read(recentlyViewedProvider.notifier).addProduct(productObj);

        // Fetch Store
        if (productObj.shopId.isNotEmpty) {
          try {
            final storeMap = await storesApi.getStoreById(productObj.shopId);
            store.value = storeMap['store'] ?? storeMap;
          } catch (e) {
            debugPrint("Error fetching store: $e");
          }

          try {
            // 1️⃣ Try AI similarity first (FAISS vector search)
            List<Product> similarList =
                await productsApi.getSimilarProducts(productId, limit: 6);

            // 2️⃣ Fallback: same-category products if AI has no embeddings yet
            if (similarList.isEmpty) {
              final productCategory = product.value?['category']?.toString();
              if (productCategory != null && productCategory.isNotEmpty) {
                // Same category from any store = truly similar
                final catList = await productsApi.getProducts(
                    category: productCategory, limit: 10);
                similarList = catList.where((p) => p.id != productId).toList();
              }
              // 3️⃣ Last resort: same-store products
              if (similarList.isEmpty && productObj.shopId.isNotEmpty) {
                final storeList =
                    await productsApi.getProducts(storeId: productObj.shopId);
                similarList =
                    storeList.where((p) => p.id != productId).toList();
              }
            }

            final storeData = store.value;
            final sName = storeData?['name_ar']?.toString() ??
                storeData?['name']?.toString();
            final sLogo = storeData?['logo_url']?.toString() ??
                storeData?['logo']?.toString();
            relatedProducts.value = similarList
                .take(4)
                .map((p) => p.copyWith(
                    storeName: p.storeName ?? sName,
                    storeLogo: p.storeLogo ?? sLogo))
                .toList();
          } catch (e) {
            debugPrint("Error fetching similar products: $e");
          }
        }
      } catch (e, stackTrace) {
        debugPrint("Error fetching product detail: $e");
        debugPrint("Stack trace: $stackTrace");
      } finally {
        isLoading.value = false;
      }
    }

    useEffect(() {
      fetchData();
      return null;
    }, [productId]);

    if (isLoading.value) {
      return const ProductDetailSkeleton();
    }

    if (product.value == null) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            onPressed: () => context.pop(),
            icon: const Icon(Icons.arrow_back_ios, color: AppColors.neutral800),
          ),
        ),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline,
                  size: 64, color: AppColors.neutral300),
              SizedBox(height: 16.h),
              Text("المنتج غير موجود",
                  style: GoogleFonts.cairo(
                      fontSize: 18.sp, color: AppColors.neutral600)),
            ],
          ),
        ),
      );
    }

    // Parse images - use actual images from API
    final images = <String>[];
    if (product.value!['images'] != null && product.value!['images'] is List) {
      for (var img in (product.value!['images'] as List)) {
        if (img != null) {
          images.add(img.toString());
        }
      }
    }
    if (images.isEmpty && product.value!['image_url'] != null) {
      images.add(product.value!['image_url'].toString());
    }
    if (images.isEmpty) {
      images
          .add('https://placehold.co/600x600/f5f5f5/999999/png?text=No+Image');
    }

    final price = (product.value!['price'] ?? 0).toDouble();
    final discountPercent =
        (product.value!['discount_percent'] ?? 0).toDouble();
    final discountedPrice = price * (1 - discountPercent / 100);
    final productName =
        product.value!['name_ar'] ?? product.value!['name'] ?? '';

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              // 1. Image Gallery
              SliverToBoxAdapter(
                child: Container(
                  color: Colors.white,
                  child: SafeArea(
                    bottom: false,
                    child: Column(
                      children: [
                        // Image Slider
                        SizedBox(
                          height: MediaQuery.of(context).size.height * 0.48,
                          child: Stack(
                            children: [
                              PageView.builder(
                                controller: pageController,
                                itemCount: images.length,
                                onPageChanged: (idx) =>
                                    activeImageIndex.value = idx,
                                itemBuilder: (context, index) {
                                  return GestureDetector(
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              PhotoGalleryViewer(
                                            images: images,
                                            initialIndex:
                                                activeImageIndex.value,
                                          ),
                                        ),
                                      );
                                    },
                                    child: Container(
                                      color: const Color(0xFFF5F5F5),
                                      child: CachedNetworkImage(
                                        imageUrl: images[index],
                                        fit: BoxFit.contain,
                                        placeholder: (context, url) =>
                                            const ShimmerImagePlaceholder(),
                                        errorWidget: (context, url, error) =>
                                            Container(
                                          color: const Color(0xFFF5F5F5),
                                          child: const Center(
                                            child: Icon(
                                              Icons
                                                  .image_not_supported_outlined,
                                              size: 48,
                                              color: AppColors.neutral300,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),

                              // Discount Badge
                              if (discountPercent > 0)
                                Positioned(
                                  top: 16.h,
                                  left: 16.w,
                                  child: Container(
                                    padding: EdgeInsets.symmetric(
                                        horizontal: 14.w, vertical: 7.h),
                                    decoration: BoxDecoration(
                                      color: Colors.red,
                                      borderRadius: BorderRadius.circular(20.r),
                                    ),
                                    child: Text(
                                      'خصم ${discountPercent.toInt()}%',
                                      style: GoogleFonts.cairo(
                                        color: Colors.white,
                                        fontSize: 12.sp,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),

                        // Image Thumbnails (if multiple images)
                        if (images.length > 1)
                          Container(
                            padding: EdgeInsets.symmetric(vertical: 12.h),
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              padding: EdgeInsets.symmetric(horizontal: 16.w),
                              child: Row(
                                children: List.generate(images.length, (index) {
                                  final isActive =
                                      activeImageIndex.value == index;
                                  return GestureDetector(
                                    onTap: () {
                                      pageController.animateToPage(
                                        index,
                                        duration:
                                            const Duration(milliseconds: 300),
                                        curve: Curves.easeInOut,
                                      );
                                    },
                                    child: Container(
                                      width: 48.w,
                                      height: 48.w,
                                      margin: EdgeInsets.only(
                                          left: index == 0 ? 0 : 8.w),
                                      decoration: BoxDecoration(
                                        borderRadius:
                                            BorderRadius.circular(8.r),
                                        border: Border.all(
                                          color: isActive
                                              ? AppColors.primary500
                                              : AppColors.neutral200,
                                          width: isActive ? 2 : 1,
                                        ),
                                      ),
                                      child: ClipRRect(
                                        borderRadius:
                                            BorderRadius.circular(6.r),
                                        child: CachedNetworkImage(
                                          imageUrl: images[index],
                                          fit: BoxFit.cover,
                                          placeholder: (context, url) =>
                                              Container(
                                                  color: AppColors.neutral100),
                                          errorWidget: (context, url, error) =>
                                              Container(
                                                  color: AppColors.neutral100),
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),

              // 2. Product Info Card
              SliverToBoxAdapter(
                child: Container(
                  margin: EdgeInsets.only(top: 8.h),
                  padding: EdgeInsets.all(20.w),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(28)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 16,
                        offset: const Offset(0, -4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Category & Favorite
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 12.w, vertical: 6.h),
                            decoration: BoxDecoration(
                              color: AppColors.primary50,
                              borderRadius: BorderRadius.circular(20.r),
                            ),
                            child: Text(
                              product.value!['category']?.toString() ?? 'عام',
                              style: GoogleFonts.cairo(
                                fontSize: 12.sp,
                                color: AppColors.primary600,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              // Share button
                              IconButton(
                                onPressed: () {
                                  ref.read(shareHelperProvider).shareProduct(
                                        productId: productId,
                                        productName: productName,
                                        price: price > 0 ? price : null,
                                      );
                                },
                                icon: const Icon(Icons.share_outlined,
                                    color: AppColors.neutral500),
                              ),

                              // Favorite button
                              IconButton(
                                onPressed: () {
                                  AppHaptics.mediumImpact();

                                  // Check Auth
                                  final authState = ref.read(authStateProvider);
                                  if (authState.value == null) {
                                    showGuestPrompt(context,
                                        feature: 'المفضلة');
                                    return;
                                  }

                                  // Create Product Model
                                  final productModel = Product(
                                    id: productId,
                                    nameAr: productName,
                                    price: price,
                                    discountPercent: discountPercent,
                                    imageUrl:
                                        images.isNotEmpty ? images[0] : null,
                                    shopId:
                                        product.value!['shop_id']?.toString() ??
                                            '',
                                  );

                                  favoritesNotifier
                                      .toggleFavorite(productModel);
                                },
                                icon: Icon(
                                  isFavorite
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  color: isFavorite
                                      ? Colors.red
                                      : AppColors.neutral500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                      SizedBox(height: 12.h),

                      // Product Name
                      Text(
                        productName,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontSize: 22.sp,
                          fontWeight: FontWeight.bold,
                          color: AppColors.neutral900,
                          height: 1.3,
                          letterSpacing: -0.3,
                        ),
                      ),

                      // Product Code Badge (if available)
                      if (product.value!['product_code'] != null) ...[
                        SizedBox(height: 12.h),
                        ProductCodeBadge(
                          productCode: product.value!['product_code'],
                          showCopyIcon: true,
                        ),
                      ],

                      SizedBox(height: 16.h),

                      // Price Section
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (price > 0) ...[
                            Flexible(
                              child: Text(
                                CurrencyFormatter.formatJOD(discountedPrice),
                                style: GoogleFonts.cairo(
                                  fontSize: 30.sp,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary600,
                                  height: 1.1,
                                ),
                              ),
                            ),
                            if (discountPercent > 0) ...[
                              SizedBox(width: 12.w),
                              Padding(
                                padding: EdgeInsets.only(bottom: 4.h),
                                child: Text(
                                  CurrencyFormatter.formatJOD(price),
                                  style: GoogleFonts.cairo(
                                    fontSize: 14.sp,
                                    decoration: TextDecoration.lineThrough,
                                    color: AppColors.neutral400,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ] else ...[
                            Container(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 16.w, vertical: 8.h),
                              decoration: BoxDecoration(
                                color: AppColors.primary50,
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                              child: Text(
                                'اسأل عن السعر',
                                style: GoogleFonts.cairo(
                                  fontSize: 16.sp,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary600,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      // Notify Me button (F7) — visible for out-of-stock products
                      if (price <= 0) ...[
                        SizedBox(height: 16.h),
                        _NotifyMeButton(productId: productId),
                      ],

                      // Quantity / Availability Badge
                      Builder(builder: (context) {
                        final rawQty = product.value!['quantity'] ??
                            product.value!['stock_quantity'] ??
                            product.value!['stock'];
                        if (rawQty == null) return const SizedBox.shrink();
                        final qty = int.tryParse(rawQty.toString()) ?? 0;
                        final inStock = qty > 0;
                        return Padding(
                          padding: EdgeInsets.only(top: 14.h),
                          child: Row(
                            children: [
                              Container(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 12.w, vertical: 6.h),
                                decoration: BoxDecoration(
                                  color: inStock
                                      ? const Color(0xFFECFDF5)
                                      : const Color(0xFFFEF2F2),
                                  borderRadius: BorderRadius.circular(20.r),
                                  border: Border.all(
                                    color: inStock
                                        ? const Color(0xFF10B981)
                                        : const Color(0xFFEF4444),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      inStock
                                          ? Icons.check_circle_outline
                                          : Icons.remove_circle_outline,
                                      size: 14.sp,
                                      color: inStock
                                          ? const Color(0xFF10B981)
                                          : const Color(0xFFEF4444),
                                    ),
                                    SizedBox(width: 6.w),
                                    Text(
                                      inStock
                                          ? 'متوفر ($qty قطعة)'
                                          : 'نفذت الكمية',
                                      style: GoogleFonts.cairo(
                                        fontSize: 12.sp,
                                        fontWeight: FontWeight.w600,
                                        color: inStock
                                            ? const Color(0xFF065F46)
                                            : const Color(0xFF991B1B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),

              // 3. Store Card
              if (store.value != null)
                SliverToBoxAdapter(
                  child: Container(
                    margin: EdgeInsets.only(top: 8.h),
                    padding: EdgeInsets.all(16.w),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16.r),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: GestureDetector(
                      onTap: () => context.push('/store/${store.value!['id']}'),
                      child: Row(
                        children: [
                          // Store Logo
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: AppColors.neutral200, width: 2),
                            ),
                            child: ClipOval(
                              child: CachedNetworkImage(
                                imageUrl: store.value!['logoUrl'] ??
                                    store.value!['logo'] ??
                                    'https://placehold.co/100x100/png',
                                fit: BoxFit.cover,
                                placeholder: (context, url) =>
                                    Container(color: AppColors.neutral100),
                                errorWidget: (context, url, error) => Container(
                                  color: AppColors.primary50,
                                  child: Center(
                                    child: Text(
                                      (store.value!['name'] ?? 'M')[0],
                                      style: GoogleFonts.cairo(
                                        fontSize: 20.sp,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primary500,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: 12.w),
                          // Store Info
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      store.value!['name_ar'] ??
                                          store.value!['name'] ??
                                          'متجر',
                                      style: GoogleFonts.cairo(
                                        fontSize: 16.sp,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.neutral900,
                                      ),
                                    ),
                                    if (store.value!['is_verified'] ??
                                        store.value!['isVerified'] ??
                                        false) ...[
                                      SizedBox(width: 4.w),
                                      const Icon(Icons.verified,
                                          size: 18,
                                          color: AppColors.primary500),
                                    ],
                                  ],
                                ),
                                SizedBox(height: 4.h),
                                Text(
                                  store.value!['category'] ?? 'متجر محلي',
                                  style: GoogleFonts.cairo(
                                    fontSize: 13.sp,
                                    color: AppColors.neutral500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Visit Store Button
                          Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 16.w, vertical: 8.h),
                            decoration: BoxDecoration(
                              color: AppColors.primary500,
                              borderRadius: BorderRadius.circular(20.r),
                            ),
                            child: Text(
                              'زيارة المتجر',
                              style: GoogleFonts.cairo(
                                fontSize: 12.sp,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // 4. Options (Colors & Sizes) - Read Only
              if (product.value!['colors_list']?.isNotEmpty == true ||
                  product.value!['sizes_list']?.isNotEmpty == true)
                SliverToBoxAdapter(
                  child: Container(
                    margin: EdgeInsets.only(top: 8.h),
                    padding: EdgeInsets.all(20.w),
                    color: Colors.white,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Colors
                        if (product.value!['colors_list']?.isNotEmpty ==
                            true) ...[
                          Text(
                            'الألوان المتوفرة',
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
                            children: (product.value!['colors_list'] as List)
                                .map<Widget>((colorName) {
                              return Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: _getColorFromText(colorName),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.neutral200,
                                    width: 1,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          SizedBox(height: 24.h),
                        ],

                        // Sizes
                        if (product.value!['sizes_list']?.isNotEmpty ==
                            true) ...[
                          Text(
                            'المقاسات المتوفرة',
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
                            children: (product.value!['sizes_list'] as List)
                                .map<Widget>((size) {
                              return Container(
                                constraints: const BoxConstraints(minWidth: 50),
                                padding: EdgeInsets.symmetric(
                                    horizontal: 12.w, vertical: 8.h),
                                decoration: BoxDecoration(
                                  color: AppColors.neutral50,
                                  borderRadius: BorderRadius.circular(8.r),
                                  border: Border.all(
                                    color: AppColors.neutral200,
                                  ),
                                ),
                                child: Text(
                                  size.toString(),
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.cairo(
                                    fontSize: 13.sp,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.neutral600,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

              // 5. Description
              SliverToBoxAdapter(
                child: Container(
                  margin: EdgeInsets.only(top: 8.h),
                  padding: EdgeInsets.all(20.w),
                  color: Colors.white,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'تفاصيل المنتج',
                        style: GoogleFonts.cairo(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.bold,
                          color: AppColors.neutral800,
                        ),
                      ),
                      SizedBox(height: 12.h),
                      Text(
                        product.value!['description']?.toString() ??
                            'لا يوجد وصف متاح لهذا المنتج.',
                        maxLines: isDescExpanded.value ? null : 4,
                        overflow:
                            isDescExpanded.value ? null : TextOverflow.ellipsis,
                        style: GoogleFonts.tajawal(
                          fontSize: 15.sp,
                          height: 1.7,
                          color: AppColors.neutral600,
                        ),
                      ),
                      if ((product.value!['description']?.toString().length ??
                              0) >
                          150)
                        TextButton(
                          onPressed: () =>
                              isDescExpanded.value = !isDescExpanded.value,
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                          ),
                          child: Text(
                            isDescExpanded.value ? 'عرض أقل' : 'عرض المزيد',
                            style: GoogleFonts.cairo(
                              color: AppColors.primary500,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // 5.5 Reviews Section
              SliverToBoxAdapter(
                child: Container(
                  margin: EdgeInsets.only(top: 8.h),
                  padding: EdgeInsets.all(20.w),
                  color: Colors.white,
                  child: ProductReviewsSection(productId: productId),
                ),
              ),

              // 6. Related Products
              if (relatedProducts.value.isNotEmpty)
                SliverToBoxAdapter(
                  child: Container(
                    margin: EdgeInsets.only(top: 8.h),
                    padding: EdgeInsets.all(20.w),
                    color: Colors.white,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'منتجات مشابهة',
                          style: GoogleFonts.cairo(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.bold,
                            color: AppColors.neutral800,
                          ),
                        ),
                        SizedBox(height: 16.h),
                        SizedBox(
                          height: 300,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: relatedProducts.value.length,
                            separatorBuilder: (_, __) => SizedBox(width: 12.w),
                            itemBuilder: (context, index) {
                              return SizedBox(
                                width: 160,
                                child: ProductCard(
                                  product: relatedProducts.value[index],
                                  heroTagSuffix: '_related_$index',
                                  onTap: () => context.push(
                                      '/product/${relatedProducts.value[index].id}'),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // Bottom Spacing
              SliverToBoxAdapter(
                  child: SizedBox(
                      height: 120 + MediaQuery.of(context).padding.bottom)),
            ],
          ),

          // Back Button
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            right: 16.w,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: IconButton(
                onPressed: () => context.pop(),
                icon: const Icon(Icons.arrow_back_ios_new,
                    size: 20, color: AppColors.neutral700),
              ),
            ),
          ),

          // Bottom Action Bar
          Positioned(
            bottom: 0.h,
            left: 0.w,
            right: 0.w,
            child: Container(
              padding: EdgeInsets.fromLTRB(
                  20, 16, 20, MediaQuery.of(context).padding.bottom + 16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 12,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  // Favorite Button
                  Container(
                    height: 52,
                    width: 52,
                    decoration: BoxDecoration(
                      color: AppColors.neutral100,
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                    child: IconButton(
                      onPressed: () {
                        AppHaptics.lightImpact();
                        final authState = ref.read(authStateProvider);
                        if (authState.value == null) {
                          showGuestPrompt(context, feature: 'المفضلة');
                          return;
                        }
                        favoritesNotifier.toggleFavorite(Product(
                          id: productId,
                          nameAr: productName,
                          price: price,
                          imageUrl: images.isNotEmpty ? images[0] : '',
                          shopId: product.value!['shop_id']?.toString() ?? '',
                        ));
                      },
                      icon: Icon(
                        isFavorite ? Icons.favorite : Icons.favorite_border,
                        color: isFavorite ? Colors.red : AppColors.neutral600,
                        size: 24,
                      ),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  // Share Button
                  Container(
                    height: 52,
                    width: 52,
                    decoration: BoxDecoration(
                      color: AppColors.neutral100,
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                    child: IconButton(
                      onPressed: () {
                        ref.read(shareHelperProvider).shareProduct(
                              productId: productId,
                              productName: productName,
                              price: price,
                            );
                      },
                      icon: const HeroIcon(
                        HeroIcons.arrowUpOnSquare,
                        size: 22,
                        color: AppColors.neutral600,
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  // Request Item Button
                  Expanded(
                    child: Container(
                      height: 56, // Slightly taller for emphasis
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(16.r),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary500.withValues(alpha: 0.3),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16.r),
                          onTap: () async {
                            AppHaptics.mediumImpact();

                            final price =
                                (product.value!['price'] ?? 0).toDouble();
                            if (price <= 0) {
                              // Ask for Price Logic -> In-App Chat

                              // 1. Check Auth
                              final authState = ref.read(authStateProvider);
                              final isLoggedIn = authState.value != null;

                              if (!isLoggedIn) {
                                showDialog(
                                  context: context,
                                  builder: (context) => Directionality(
                                    textDirection: TextDirection.rtl,
                                    child: AlertDialog(
                                      shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(16.r),
                                      ),
                                      title: Row(
                                        children: [
                                          const Icon(Icons.login,
                                              color: AppColors.primary500),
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
                                        'يجب تسجيل الدخول لمراسلة المتجر',
                                        style: GoogleFonts.cairo(),
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(context),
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
                                            backgroundColor:
                                                AppColors.primary500,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8.r),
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

                              final userId = authState.value!.uid;
                              final storeId = (store.value?['id'] ??
                                      product.value!['shop_id'])
                                  .toString();
                              final storeName = store.value?['name_ar'] ??
                                  store.value?['name'] ??
                                  'المتجر';
                              final storeImage = store.value?['logo_url'] ??
                                  store.value?['logo'] ??
                                  store.value?['image_url'];

                              // 2. Obtain Chat ID from Backend
                              String chatId = '${userId}_$storeId';

                              final productImg =
                                  (images.isNotEmpty) ? images[0] : null;
                              final productName = product.value!['name_ar'] ??
                                  product.value!['name'] ??
                                  'المنتج';

                              try {
                                // Create or get chat document from backend
                                final chatApi = ref.read(chatApiProvider);
                                final chatData =
                                    await chatApi.getOrCreateChat(storeId);
                                chatId = chatData['id'] ?? chatId;

                                // 3. Send Initial Message (Product Inquiry)
                                // Send text message
                                await chatService.sendMessage(
                                  chatId: chatId,
                                  senderId: userId,
                                  recipientId: storeId,
                                  text:
                                      'مرحباً، أنا مهتم بهذا المنتج: $productName. هل يمكن معرفة السعر؟',
                                );

                                // Send image if available
                                if (productImg != null) {
                                  await chatService.sendMessage(
                                    chatId: chatId,
                                    senderId: userId,
                                    recipientId: storeId,
                                    imageUrl: productImg,
                                  );
                                }
                              } catch (e) {
                                debugPrint('Error sending initial message: $e');
                              }

                              // 4. Navigate to Chat Screen
                              if (context.mounted) {
                                context.push(
                                  '/chat/$chatId',
                                  extra: {
                                    'title': storeName,
                                    'avatar': storeImage,
                                    'recipientId': storeId,
                                    'storeName': storeName,
                                    'storeImage': storeImage,
                                  },
                                );
                              }
                              return;
                            }

                            // Request Item Logic
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (context) => ProductSelectionSheet(
                                product: product.value!,
                                store: store.value ?? {},
                                images: images,
                              ),
                            );
                          },
                          child: Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                HeroIcon(
                                  (product.value!['price'] ?? 0).toDouble() > 0
                                      ? HeroIcons.shoppingBag
                                      : HeroIcons
                                          .chatBubbleLeftRight, // Changed icon
                                  color: Colors.white,
                                  size: 24,
                                ),
                                SizedBox(width: 12.w),
                                Text(
                                  (product.value!['price'] ?? 0).toDouble() > 0
                                      ? 'اطلب القطعه'
                                      : 'اسأل عن السعر',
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
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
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

/// Notify-Me button widget (F7): subscribe for restock notifications.
class _NotifyMeButton extends HookConsumerWidget {
  final String productId;
  const _NotifyMeButton({required this.productId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSubscribed = useState<bool?>(null); // null = loading
    final isSaving = useState(false);

    useEffect(() {
      Future.microtask(() async {
        final result = await ref
            .read(productRepositoryProvider)
            .getNotifyMeStatus(productId);
        isSubscribed.value = result.fold((_) => false, (v) => v);
      });
      return null;
    }, const []);

    Future<void> toggle() async {
      if (isSaving.value) return;
      isSaving.value = true;
      final current = isSubscribed.value ?? false;
      try {
        if (current) {
          await ref
              .read(productRepositoryProvider)
              .unsubscribeNotifyMe(productId);
        } else {
          await ref
              .read(productRepositoryProvider)
              .subscribeNotifyMe(productId);
        }
        isSubscribed.value = !current;
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                !current ? 'سنخطرك عند توفر المنتج' : 'تم إلغاء الاشتراك',
                style: GoogleFonts.cairo(),
              ),
              backgroundColor: AppColors.primary500,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content:
                  Text('فشل العملية، حاول لاحقاً', style: GoogleFonts.cairo()),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } finally {
        isSaving.value = false;
      }
    }

    if (isSubscribed.value == null) {
      return const SizedBox.shrink();
    }

    final subscribed = isSubscribed.value!;
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton.icon(
        onPressed: isSaving.value ? null : toggle,
        style: OutlinedButton.styleFrom(
          side: BorderSide(
            color: subscribed ? Colors.green : AppColors.primary400,
            width: 1.5,
          ),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
        ),
        icon: Icon(
          subscribed ? Icons.notifications_active : Icons.notifications_none,
          color: subscribed ? Colors.green : AppColors.primary600,
          size: 20,
        ),
        label: Text(
          subscribed ? 'سيتم إخطارك عند التوفر ✓' : 'أخطرني عند التوفر',
          style: GoogleFonts.cairo(
            fontWeight: FontWeight.bold,
            color: subscribed ? Colors.green : AppColors.primary600,
          ),
        ),
      ),
    );
  }
}
