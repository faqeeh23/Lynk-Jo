import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart' hide Store;
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:flutter/foundation.dart';

import '../../core/models/product_model.dart';
import '../../core/providers/api_providers.dart'; // productsApiProvider
import '../../core/theme/app_colors.dart';
import '../../core/utils/haptics.dart';
import '../../core/services/analytics_service.dart';
import '../../shared/cards/product_card.dart';
import '../../shared/widgets/glass_container.dart';

class VisualSearchScreen extends HookConsumerWidget {
  const VisualSearchScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // State
    final selectedImageBytes = useState<Uint8List?>(null);
    final selectedImageName = useState<String?>(null);
    final searchResults = useState<List<Map<String, dynamic>>>([]);
    final isAnalyzing = useState(false);
    final analysisController =
        useAnimationController(duration: const Duration(seconds: 2));

    // Filter state
    final selectedCity = useState<String?>(null);
    final selectedStoreType = useState<String>('all'); // all, physical, online

    // Animation loop
    useEffect(() {
      if (isAnalyzing.value) {
        analysisController.repeat(reverse: true);
      } else {
        analysisController.stop();
        analysisController.reset();
      }
      return null;
    }, [isAnalyzing.value]);

    // Extract unique cities from results
    final availableCities = useMemoized(() {
      final cities = <String>{};
      for (final item in searchResults.value) {
        final gov = item['store_governorate']?.toString() ?? '';
        if (gov.isNotEmpty) cities.add(gov);
      }
      return cities.toList()..sort();
    }, [searchResults.value]);

    // Filter results based on city and store type
    final filteredResults = useMemoized(() {
      return searchResults.value.where((item) {
        // City filter
        if (selectedCity.value != null) {
          final gov = item['store_governorate']?.toString() ?? '';
          if (gov != selectedCity.value) return false;
        }

        // Store type filter
        if (selectedStoreType.value == 'physical') {
          final type = item['store_type']?.toString() ?? 'physical';
          if (type == 'online') return false;
        } else if (selectedStoreType.value == 'online') {
          final type = item['store_type']?.toString() ?? 'physical';
          if (type != 'online') return false;
        }

        return true;
      }).toList();
    }, [searchResults.value, selectedCity.value, selectedStoreType.value]);

    Future<void> handleSearch(Uint8List bytes, String name) async {
      isAnalyzing.value = true;
      searchResults.value = [];
      selectedCity.value = null;
      selectedStoreType.value = 'all';

      try {
        final productsApi = ref.read(productsApiProvider);
        final rawResults = await productsApi.visualSearchRaw(
          imageBytes: bytes,
          fileName: name,
        );

        searchResults.value = rawResults;
        AppHaptics.heavyImpact();

        // Track analytics
        ref.read(analyticsProvider).logVisualSearch(
              resultsCount: rawResults.length,
            );
      } catch (e) {
        debugPrint('Search error: $e');
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('حدث خطأ أثناء البحث')),
          );
        }
      } finally {
        isAnalyzing.value = false;
      }
    }

    Future<void> pickImage(ImageSource source) async {
      final picker = ImagePicker();
      final image = await picker.pickImage(source: source, imageQuality: 80);

      if (image != null) {
        final bytes = await image.readAsBytes();
        selectedImageBytes.value = bytes;
        selectedImageName.value = image.name;
        handleSearch(bytes, image.name);
      }
    }

    void clearImage() {
      selectedImageBytes.value = null;
      selectedImageName.value = null;
      searchResults.value = [];
      selectedCity.value = null;
      selectedStoreType.value = 'all';
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Background Blobs
          Positioned(
            top: -50,
            right: -50,
            child: CircleAvatar(
                radius: 150,
                backgroundColor: AppColors.primary50.withValues(alpha: 0.5)),
          ),

          CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverAppBar(
                pinned: true,
                elevation: 0,
                backgroundColor: Colors.white.withValues(alpha: 0.8),
                toolbarHeight: 70,
                flexibleSpace: ClipRRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(color: Colors.transparent),
                  ),
                ),
                leading: IconButton(
                  onPressed: () => context.pop(),
                  icon: const HeroIcon(HeroIcons.arrowRight, size: 24),
                  color: AppColors.neutral900,
                ),
                title: Text(
                  "البحث بالصور",
                  style: GoogleFonts.cairo(
                      fontSize: 20.sp,
                      fontWeight: FontWeight.w900,
                      color: AppColors.neutral900),
                ),
                centerTitle: true,
              ),

              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(24.w),
                  child: Column(
                    children: [
                      // Upload Area or Image Preview
                      if (selectedImageBytes.value == null)
                        _UploadPlaceholder(
                            onTap: () => _showPickerOptions(context, pickImage))
                      else
                        _ImageDetailView(
                          imageBytes: selectedImageBytes.value!,
                          isAnalyzing: isAnalyzing.value,
                          animation: analysisController,
                          onClear: clearImage,
                        ),

                      SizedBox(height: 32.h),

                      if (searchResults.value.isNotEmpty) ...[
                        // Results Header
                        Row(
                          children: [
                            const HeroIcon(HeroIcons.sparkles,
                                size: 20, color: AppColors.primaryColor),
                            SizedBox(width: 8.w),
                            Text(
                              "نتائج مشابهة",
                              style: GoogleFonts.cairo(
                                  fontSize: 18.sp,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.neutral900),
                            ),
                            const Spacer(),
                            Container(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 10.w, vertical: 4.h),
                              decoration: BoxDecoration(
                                color: AppColors.primary50,
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                              child: Text(
                                "${filteredResults.length}",
                                style: GoogleFonts.cairo(
                                    fontSize: 13.sp,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primaryColor),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 16.h),

                        // ═══════════════════════════════════════
                        // FILTER CHIPS
                        // ═══════════════════════════════════════

                        // Store Type Filter
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _FilterChip(
                                label: "الكل",
                                isSelected: selectedStoreType.value == 'all',
                                onTap: () => selectedStoreType.value = 'all',
                              ),
                              SizedBox(width: 8.w),
                              _FilterChip(
                                label: "متجر فعلي",
                                icon: HeroIcons.buildingStorefront,
                                isSelected:
                                    selectedStoreType.value == 'physical',
                                onTap: () =>
                                    selectedStoreType.value = 'physical',
                              ),
                              SizedBox(width: 8.w),
                              _FilterChip(
                                label: "متجر إلكتروني",
                                icon: HeroIcons.globeAlt,
                                isSelected: selectedStoreType.value == 'online',
                                onTap: () => selectedStoreType.value = 'online',
                              ),
                            ],
                          ),
                        ),

                        SizedBox(height: 10.h),

                        // City Filter
                        if (availableCities.isNotEmpty)
                          SizedBox(
                            height: 38,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: availableCities.length + 1,
                              separatorBuilder: (_, __) => SizedBox(width: 8.w),
                              itemBuilder: (context, index) {
                                if (index == 0) {
                                  return _FilterChip(
                                    label: "كل المدن",
                                    icon: HeroIcons.mapPin,
                                    isSelected: selectedCity.value == null,
                                    onTap: () => selectedCity.value = null,
                                  );
                                }
                                final city = availableCities[index - 1];
                                return _FilterChip(
                                  label: city,
                                  isSelected: selectedCity.value == city,
                                  onTap: () => selectedCity.value = city,
                                );
                              },
                            ),
                          ),

                        SizedBox(height: 8.h),
                      ],
                    ],
                  ),
                ),
              ),

              // Results Grid
              if (filteredResults.isNotEmpty)
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: 20.w),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 200,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.55,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final item = filteredResults[index];
                        final product = Product(
                          id: item['id'].toString(),
                          nameAr: item['name_ar'] ?? item['name'] ?? '',
                          price: (item['price'] ?? 0).toDouble(),
                          imageUrl:
                              (item['images'] as List?)?.isNotEmpty == true
                                  ? item['images'][0]
                                  : 'https://placehold.co/300x300/png',
                          shopId: item['shop_id']?.toString() ?? '',
                          storeName: item['store_name']?.toString() ??
                              item['store_name_ar']?.toString(),
                          storeLogo: item['store_logo']?.toString() ??
                              item['store_logo_url']?.toString() ??
                              item['logo_url']?.toString() ??
                              item['shop_logo']?.toString() ??
                              item['store_image']?.toString(),
                        );

                        return Stack(
                          children: [
                            ProductCard(
                              product: product,
                              heroTagSuffix: 'visual_$index',
                              onTap: () =>
                                  context.push('/product/${product.id}'),
                            ),
                            Positioned(
                              top: 8.h,
                              left: 8.w,
                              child: GlassContainer(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 8.w, vertical: 4.h),
                                borderRadius: 8,
                                opacity: 0.2,
                                child: Text(
                                  "${((item['similarity_score'] ?? 0) * 100).round()}% مطابقة",
                                  style: GoogleFonts.cairo(
                                      fontSize: 10.sp,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                      childCount: filteredResults.length,
                    ),
                  ),
                )
              else if (!isAnalyzing.value &&
                  selectedImageBytes.value != null &&
                  searchResults.value.isNotEmpty)
                // Filters produced 0 results
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(40.w),
                    child: Column(
                      children: [
                        const HeroIcon(HeroIcons.funnel,
                            size: 48, color: AppColors.neutral300),
                        SizedBox(height: 16.h),
                        Text("لا توجد نتائج تطابق الفلتر",
                            style: GoogleFonts.cairo(
                                fontSize: 16.sp, color: AppColors.neutral500)),
                        SizedBox(height: 8.h),
                        GestureDetector(
                          onTap: () {
                            selectedCity.value = null;
                            selectedStoreType.value = 'all';
                          },
                          child: Text("إعادة تعيين",
                              style: GoogleFonts.cairo(
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primaryColor)),
                        ),
                      ],
                    ),
                  ),
                )
              else if (!isAnalyzing.value && selectedImageBytes.value != null)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: Text("لم نجد منتجات مشابهة حالياً")),
                ),

              SliverToBoxAdapter(child: SizedBox(height: 100.h)),
            ],
          ),
        ],
      ),
    );
  }

  void _showPickerOptions(BuildContext context, Function(ImageSource) onPick) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      useRootNavigator: true,
      builder: (ctx) => Container(
        padding: EdgeInsets.all(24.w),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: AppColors.neutral200,
                    borderRadius: BorderRadius.circular(2.r))),
            SizedBox(height: 24.h),
            Text("اختر مصدر الصورة",
                style: GoogleFonts.cairo(
                    fontSize: 18.sp, fontWeight: FontWeight.w900)),
            SizedBox(height: 24.h),
            Row(
              children: [
                Expanded(
                  child: _PickerButton(
                    label: "المعرض",
                    icon: HeroIcons.photo,
                    color: AppColors.primary500,
                    onTap: () {
                      Navigator.pop(ctx);
                      onPick(ImageSource.gallery);
                    },
                  ),
                ),
                SizedBox(width: 16.w),
                Expanded(
                  child: _PickerButton(
                    label: "الكاميرا",
                    icon: HeroIcons.camera,
                    color: const Color(0xFF8B5CF6),
                    onTap: () {
                      Navigator.pop(ctx);
                      onPick(ImageSource.camera);
                    },
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// FILTER CHIP WIDGET
// ═══════════════════════════════════════════════════════════════════

class _FilterChip extends StatelessWidget {
  final String label;
  final HeroIcons? icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary500 : Colors.white,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(
            color: isSelected ? AppColors.primary500 : AppColors.neutral200,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary500.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              HeroIcon(icon!,
                  size: 14,
                  color: isSelected ? Colors.white : AppColors.neutral600),
              SizedBox(width: 6.w),
            ],
            Text(
              label,
              style: GoogleFonts.cairo(
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : AppColors.neutral700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// UPLOAD PLACEHOLDER
// ═══════════════════════════════════════════════════════════════════

class _UploadPlaceholder extends StatelessWidget {
  final VoidCallback onTap;
  const _UploadPlaceholder({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 350,
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.primary50.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(32.r),
          border: Border.all(
              color: AppColors.primary200, style: BorderStyle.solid, width: 2),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(20.w),
              decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                        color: AppColors.primary500.withValues(alpha: 0.1),
                        blurRadius: 20,
                        offset: const Offset(0, 10)),
                  ]),
              child: const HeroIcon(HeroIcons.cloudArrowUp,
                  size: 48, color: AppColors.primaryColor),
            ),
            SizedBox(height: 20.h),
            Text("اضغط لرفع صورة",
                style: GoogleFonts.cairo(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.bold,
                    color: AppColors.neutral900)),
            Text("أو التقط صورة بالكاميرا فوراً",
                style: GoogleFonts.cairo(
                    fontSize: 14.sp, color: AppColors.neutral500)),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// IMAGE DETAIL VIEW
// ═══════════════════════════════════════════════════════════════════

class _ImageDetailView extends StatelessWidget {
  final Uint8List imageBytes;
  final bool isAnalyzing;
  final Animation<double> animation;
  final VoidCallback onClear;

  const _ImageDetailView(
      {required this.imageBytes,
      required this.isAnalyzing,
      required this.animation,
      required this.onClear});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(32.r),
              child: Image.memory(
                imageBytes,
                height: 400,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),

            // Scanning Line
            if (isAnalyzing)
              AnimatedBuilder(
                animation: animation,
                builder: (context, child) {
                  return Positioned(
                    top: 400.h * animation.value,
                    left: 0.w,
                    right: 0.w,
                    child: Container(
                      height: 4,
                      decoration: BoxDecoration(
                        boxShadow: [
                          BoxShadow(
                              color:
                                  AppColors.primaryColor.withValues(alpha: 0.8),
                              blurRadius: 15,
                              spreadRadius: 4),
                        ],
                      ),
                    ),
                  );
                },
              ),

            // Close Button
            Positioned(
              top: 16.h,
              left: 16.w,
              child: GestureDetector(
                onTap: onClear,
                child: GlassContainer(
                  padding: EdgeInsets.all(8.w),
                  borderRadius: 12,
                  child: const HeroIcon(HeroIcons.xMark,
                      size: 20, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 20.h),
        if (isAnalyzing)
          Text("جاري البحث عن منتجات مشابهة...",
              style: GoogleFonts.cairo(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryColor)),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// PICKER BUTTON
// ═══════════════════════════════════════════════════════════════════

class _PickerButton extends StatelessWidget {
  final String label;
  final HeroIcons icon;
  final Color color;
  final VoidCallback onTap;

  const _PickerButton(
      {required this.label,
      required this.icon,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 24.h),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            HeroIcon(icon, size: 32, color: color),
            SizedBox(height: 12.h),
            Text(label,
                style: GoogleFonts.cairo(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    color: color)),
          ],
        ),
      ),
    );
  }
}
