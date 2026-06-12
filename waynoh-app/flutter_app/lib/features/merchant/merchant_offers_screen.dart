import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/theme/app_colors.dart';
import 'presentation/providers/merchant_repository_provider.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class MerchantOffersScreen extends HookConsumerWidget {
  const MerchantOffersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;

    final isLoading = useState(true);
    final isRefreshing = useState(false);
    final isSaving = useState(false);

    final products = useState<List<dynamic>>([]);
    final selectedIds = useState<Set<String>>({});
    final discountPercent = useState(10);
    final discountNote = useTextEditingController();
    final storeId = useState<String?>(null);

    Future<void> loadProducts() async {
      if (user == null) return;
      try {
        final uid = user['uid'] ?? user['id'] ?? '';
        final storeResult =
            await ref.read(merchantRepositoryProvider).getMyStore(uid);
        await storeResult.fold(
          (_) async {},
          (myStore) async {
            final sid = myStore['id']?.toString();
            if (sid != null) {
              storeId.value = sid;
              final prodResult =
                  await ref.read(merchantRepositoryProvider).getMyProducts(sid);
              prodResult.fold(
                (_) {},
                (prods) => products.value = prods,
              );
            }
          },
        );
      } catch (e) {
        debugPrint('Error loading products for offers: $e');
      } finally {
        isLoading.value = false;
        isRefreshing.value = false;
      }
    }

    useEffect(() {
      loadProducts();
      return null;
    }, [user != null]);

    Future<void> applyDiscount() async {
      if (selectedIds.value.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("اختر منتجات لتطبيق العرض")));
        return;
      }
      isSaving.value = true;
      final result = await ref
          .read(merchantRepositoryProvider)
          .applyDiscount(selectedIds.value.toList(), {
        'discount_percent': discountPercent.value,
        'discount_note': discountNote.text,
      });
      if (context.mounted) {
        result.fold(
          (f) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text("حدث خطأ: ${f.message}"),
              backgroundColor: Colors.red)),
          (_) async {
            await loadProducts();
            selectedIds.value = {};
            discountNote.clear();
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("تم تطبيق الخصم بنجاح")));
            }
          },
        );
      }
      isSaving.value = false;
    }

    Future<void> clearDiscount() async {
      if (selectedIds.value.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("اختر منتجات لإزالة الخصم")));
        return;
      }
      isSaving.value = true;
      final result = await ref
          .read(merchantRepositoryProvider)
          .applyDiscount(selectedIds.value.toList(), {
        'discount_percent': 0,
        'discount_note': '',
      });
      if (context.mounted) {
        result.fold(
          (_) {},
          (_) async {
            await loadProducts();
            selectedIds.value = {};
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("تم إزالة الخصم بنجاح")));
            }
          },
        );
      }
      isSaving.value = false;
    }

    final discountedProducts = products.value
        .where((p) =>
            (double.tryParse(p['discount_percent']?.toString() ?? '0') ?? 0) >
            0)
        .toList();

    if (isLoading.value) {
      return const Scaffold(
          body: Center(
              child: CircularProgressIndicator(color: AppColors.primary500)));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text(
          "العروض والخصومات",
          style: GoogleFonts.cairo(
              fontWeight: FontWeight.bold,
              fontSize: 17.sp,
              color: const Color(0xFF1E293B)),
        ),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_forward, color: Color(0xFF1E293B)),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: loadProducts,
        color: AppColors.primary500,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(15.w),
          child: Column(
            children: [
              // Discount Builder
              _OfferSection(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text("إنشاء عرض جديد",
                            style: GoogleFonts.cairo(
                                fontWeight: FontWeight.bold, fontSize: 16.sp)),
                        SizedBox(width: 10.w),
                        const Icon(Icons.percent,
                            color: AppColors.primary500, size: 24),
                      ],
                    ),
                    SizedBox(height: 20.h),
                    Text("نسبة الخصم",
                        style: GoogleFonts.cairo(
                            fontWeight: FontWeight.bold,
                            fontSize: 14.sp,
                            color: Colors.grey)),
                    SizedBox(height: 10.h),
                    _DiscountToggle(
                      value: discountPercent.value,
                      onChanged: (val) => discountPercent.value = val,
                    ),
                    SizedBox(height: 15.h),
                    _QuickPercents(
                      selected: discountPercent.value,
                      onSelected: (val) => discountPercent.value = val,
                    ),
                    SizedBox(height: 20.h),
                    Text("نص العرض (اختياري)",
                        style: GoogleFonts.cairo(
                            fontWeight: FontWeight.bold,
                            fontSize: 14.sp,
                            color: Colors.grey)),
                    SizedBox(height: 8.h),
                    TextField(
                      controller: discountNote,
                      textAlign: TextAlign.right,
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: "مثال: خصم نهاية الأسبوع",
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12.r),
                            borderSide:
                                const BorderSide(color: Color(0xFFE2E8F0))),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                      ),
                    ),
                    SizedBox(height: 20.h),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: isSaving.value ? null : clearDiscount,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFF1F5F9),
                              foregroundColor: const Color(0xFF1E293B),
                              padding: EdgeInsets.symmetric(vertical: 14.h),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12.r)),
                              elevation: 0,
                            ),
                            child: Text("إزالة الخصم",
                                style: GoogleFonts.cairo(
                                    fontWeight: FontWeight.bold)),
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: isSaving.value ? null : applyDiscount,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary500,
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.symmetric(vertical: 14.h),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12.r)),
                              elevation: 0,
                            ),
                            child: isSaving.value
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                        color: Colors.white, strokeWidth: 2))
                                : Text("تطبيق الخصم",
                                    style: GoogleFonts.cairo(
                                        fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              SizedBox(height: 15.h),

              // Product Selection
              _OfferSection(
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton(
                          onPressed: () {
                            if (selectedIds.value.length ==
                                products.value.length) {
                              selectedIds.value = {};
                            } else {
                              selectedIds.value = products.value
                                  .map((p) => p['id'].toString())
                                  .toSet();
                            }
                          },
                          child: Text(
                            selectedIds.value.length == products.value.length
                                ? "إلغاء الكل"
                                : "تحديد الكل",
                            style: GoogleFonts.cairo(
                                color: AppColors.primary500,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                        Text("اختر المنتجات",
                            style: GoogleFonts.cairo(
                                fontWeight: FontWeight.bold, fontSize: 16.sp)),
                      ],
                    ),
                    SizedBox(height: 15.h),
                    if (products.value.isEmpty)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: 40.h),
                        child: Column(
                          children: [
                            const Icon(Icons.inventory_2_outlined,
                                size: 50, color: Color(0xFFE2E8F0)),
                            SizedBox(height: 10.h),
                            Text("لا توجد منتجات",
                                style: GoogleFonts.cairo(color: Colors.grey)),
                          ],
                        ),
                      )
                    else
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 200,
                                crossAxisSpacing: 10,
                                mainAxisSpacing: 10,
                                childAspectRatio: 0.8),
                        itemCount: products.value.length,
                        itemBuilder: (ctx, idx) {
                          final p = products.value[idx];
                          final id = p['id'].toString();
                          final isSelected = selectedIds.value.contains(id);
                          final image = p['image_url'] ??
                              (p['images'] != null &&
                                      (p['images'] as List).isNotEmpty
                                  ? p['images'][0]
                                  : null);
                          final hasDiscount = (double.tryParse(
                                      p['discount_percent']?.toString() ??
                                          '0') ??
                                  0) >
                              0;

                          return GestureDetector(
                            onTap: () {
                              if (isSelected) {
                                selectedIds.value = Set.from(selectedIds.value)
                                  ..remove(id);
                              } else {
                                selectedIds.value = {...selectedIds.value, id};
                              }
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.primary50
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(12.r),
                                border: Border.all(
                                    color: isSelected
                                        ? AppColors.primary500
                                        : const Color(0xFFF1F5F9),
                                    width: 2),
                              ),
                              child: Stack(
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      SizedBox(height: 10.h),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(10.r),
                                        child: image != null
                                            ? Image.network(image,
                                                width: 80,
                                                height: 80,
                                                fit: BoxFit.cover)
                                            : Container(
                                                width: 80,
                                                height: 80,
                                                color: const Color(0xFFF1F5F9),
                                                child: const Icon(
                                                    Icons.image_outlined,
                                                    color: Colors.grey)),
                                      ),
                                      SizedBox(height: 8.h),
                                      Padding(
                                        padding: EdgeInsets.symmetric(
                                            horizontal: 10.w),
                                        child: Text(
                                            p['name_ar'] ?? p['name'] ?? '',
                                            textAlign: TextAlign.center,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.cairo(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 13.sp)),
                                      ),
                                      Text("${p['price']} د.أ",
                                          style: GoogleFonts.cairo(
                                              fontSize: 12.sp,
                                              color: Colors.grey)),
                                    ],
                                  ),
                                  if (isSelected)
                                    Positioned(
                                        top: 8.h,
                                        right: 8.w,
                                        child: const CircleAvatar(
                                            radius: 11,
                                            backgroundColor:
                                                AppColors.primary500,
                                            child: Icon(Icons.check,
                                                size: 14,
                                                color: Colors.white))),
                                  if (hasDiscount)
                                    Positioned(
                                        top: 8.h,
                                        left: 8.w,
                                        child: Container(
                                            padding: EdgeInsets.symmetric(
                                                horizontal: 6.w, vertical: 2.h),
                                            decoration: BoxDecoration(
                                                color: Colors.red,
                                                borderRadius:
                                                    BorderRadius.circular(8.r)),
                                            child: Text(
                                                "-${p['discount_percent']}%",
                                                style: GoogleFonts.cairo(
                                                    color: Colors.white,
                                                    fontSize: 10.sp,
                                                    fontWeight:
                                                        FontWeight.bold)))),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),

              if (discountedProducts.isNotEmpty) ...[
                SizedBox(height: 15.h),
                _OfferSection(
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text("المنتجات المخفضة",
                              style: GoogleFonts.cairo(
                                  fontWeight: FontWeight.bold, fontSize: 16.sp)),
                          SizedBox(width: 10.w),
                          const Icon(Icons.local_offer_outlined,
                              color: Colors.green, size: 24),
                        ],
                      ),
                      SizedBox(height: 15.h),
                      ...discountedProducts.map((p) => Container(
                            margin: EdgeInsets.only(bottom: 10.h),
                            padding: EdgeInsets.all(12.w),
                            decoration: BoxDecoration(
                                color: const Color(0xFFECFDF5),
                                borderRadius: BorderRadius.circular(12.r)),
                            child: Row(
                              children: [
                                IconButton(
                                  onPressed: () {
                                    selectedIds.value = {p['id'].toString()};
                                    discountPercent.value = int.tryParse(
                                            p['discount_percent'].toString()) ??
                                        10;
                                    discountNote.text =
                                        p['discount_note'] ?? '';
                                    // Scroll to top - handled automatically by state change usually
                                  },
                                  icon: const Icon(Icons.edit_outlined,
                                      color: AppColors.primary500, size: 20),
                                ),
                                const Spacer(),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(p['name_ar'] ?? p['name'] ?? '',
                                        style: GoogleFonts.cairo(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14.sp)),
                                    if (p['discount_note'] != null &&
                                        p['discount_note'].isNotEmpty)
                                      Text(p['discount_note'],
                                          style: GoogleFonts.cairo(
                                              fontSize: 12.sp,
                                              color: Colors.grey)),
                                  ],
                                ),
                                SizedBox(width: 12.w),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                      horizontal: 10.w, vertical: 5.h),
                                  decoration: BoxDecoration(
                                      color: Colors.green,
                                      borderRadius: BorderRadius.circular(8.r)),
                                  child: Text("خصم ${p['discount_percent']}%",
                                      style: GoogleFonts.cairo(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12.sp)),
                                ),
                              ],
                            ),
                          )),
                    ],
                  ),
                ),
              ],
              SizedBox(height: 40.h),
            ],
          ),
        ),
      ),
    );
  }
}

class _OfferSection extends StatelessWidget {
  final Widget child;
  const _OfferSection({required this.child});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)
          ]),
      child: child,
    );
  }
}

class _DiscountToggle extends StatelessWidget {
  final int value;
  final Function(int) onChanged;
  const _DiscountToggle({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 15.h),
      decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(16.r)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
              onPressed: () => onChanged(value < 90 ? value + 5 : value),
              icon: const Icon(Icons.add_circle_outline)),
          SizedBox(width: 20.w),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(value.toString(),
                  style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold,
                      fontSize: 40.sp,
                      color: AppColors.primary500)),
              Text("%",
                  style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold,
                      fontSize: 20.sp,
                      color: AppColors.primary500)),
            ],
          ),
          SizedBox(width: 20.w),
          IconButton(
              onPressed: () => onChanged(value > 5 ? value - 5 : value),
              icon: const Icon(Icons.remove_circle_outline)),
        ],
      ),
    );
  }
}

class _QuickPercents extends StatelessWidget {
  final int selected;
  final Function(int) onSelected;
  const _QuickPercents({required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [10, 25, 50, 70]
          .map((p) => Padding(
                padding: EdgeInsets.only(left: 8.w),
                child: ChoiceChip(
                  label: Text("$p%"),
                  selected: selected == p,
                  onSelected: (val) => onSelected(p),
                  selectedColor: AppColors.primary500,
                  backgroundColor: const Color(0xFFF1F5F9),
                  labelStyle: GoogleFonts.cairo(
                      color: selected == p
                          ? Colors.white
                          : const Color(0xFF64748B),
                      fontWeight: FontWeight.bold),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20.r)),
                  side: BorderSide.none,
                ),
              ))
          .toList(),
    );
  }
}
