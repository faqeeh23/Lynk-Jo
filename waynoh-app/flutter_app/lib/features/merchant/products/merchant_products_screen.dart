import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../presentation/providers/merchant_repository_provider.dart';
import '../widgets/stock_badge.dart';
import '../widgets/inventory_quick_edit_dialog.dart';
import '../services/inventory_api.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class MerchantProductsScreen extends HookConsumerWidget {
  const MerchantProductsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;

    final products = useState<List<dynamic>>([]);
    final isLoading = useState(true);
    final storeId = useState<String?>(null);

    Future<void> loadProducts() async {
      if (user == null) return;
      isLoading.value = true;
      try {
        if (storeId.value == null) {
          final uid = user['uid'] ?? user['id'] ?? '';
          final storeResult =
              await ref.read(merchantRepositoryProvider).getMyStore(uid);
          storeResult.fold(
            (_) {},
            (store) => storeId.value = store['id']?.toString(),
          );
        }

        if (storeId.value != null) {
          final prodResult = await ref
              .read(merchantRepositoryProvider)
              .getMyProducts(storeId.value!);
          prodResult.fold(
            (_) {},
            (prods) => products.value = prods,
          );
        }
      } catch (e) {
        debugPrint('Error loading merchant products: $e');
      } finally {
        isLoading.value = false;
      }
    }

    useEffect(() {
      loadProducts();
      return null;
    }, [user != null]);

    Future<void> toggleProductStatus(dynamic item) async {
      final originalStatus = item['isActive'] ?? true;
      final newStatus = !originalStatus;

      // Optimistic Update
      products.value = products.value
          .map((p) => p['id'] == item['id'] ? {...p, 'isActive': newStatus} : p)
          .toList();

      final result = await ref
          .read(merchantRepositoryProvider)
          .updateProductStatus(item['id'].toString(), newStatus);
      result.fold(
        (_) {
          products.value = products.value
              .map((p) => p['id'] == item['id']
                  ? {...p, 'isActive': originalStatus}
                  : p)
              .toList();
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text("فشل تحديث حالة المنتج"),
                backgroundColor: Colors.red));
          }
        },
        (_) {},
      );
    }

    Future<void> deleteProduct(String id) async {
      final originalList = products.value;
      products.value = products.value.where((p) => p['id'] != id).toList();

      final result =
          await ref.read(merchantRepositoryProvider).deleteProduct(id);
      result.fold(
        (_) {
          products.value = originalList;
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text("فشل حذف المنتج"), backgroundColor: Colors.red));
          }
        },
        (_) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text("تم حذف المنتج بنجاح"),
                backgroundColor: Colors.green));
          }
        },
      );
    }

    void confirmDelete(dynamic item) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
          title: Text("حذف المنتج",
              textAlign: TextAlign.right,
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
          content: Text("هل أنت متأكد من حذف \"${item['name_ar']}\"؟",
              textAlign: TextAlign.right, style: GoogleFonts.cairo()),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text("إلغاء")),
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                deleteProduct(item['id']);
              },
              child: const Text("حذف",
                  style: TextStyle(
                      color: Colors.red, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text(
          "منتجــاتي",
          style: GoogleFonts.cairo(
              fontWeight: FontWeight.w800,
              color: const Color(0xFF1E293B),
              fontSize: 18.sp),
        ),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_forward, color: Color(0xFF1E293B)),
        ),
        actions: [
          IconButton(
            onPressed: () => context.push('/merchant/products/bulk-upload'),
            icon: const HeroIcon(HeroIcons.arrowUpTray,
                color: AppColors.primary500, size: 24),
            tooltip: 'استيراد جماعي',
          ),
          IconButton(
            onPressed: () => context.push('/merchant/products/add'),
            icon: const HeroIcon(HeroIcons.plusCircle,
                color: AppColors.primary500, size: 28),
          ),
          SizedBox(width: 10.w),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFFE2E8F0), height: 1),
        ),
      ),
      body: isLoading.value
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary500))
          : products.value.isEmpty
              ? _EmptyProducts(
                  onAdd: () => context.push('/merchant/products/add'))
              : ListView.builder(
                  padding: EdgeInsets.all(15.w),
                  itemCount: products.value.length,
                  itemBuilder: (ctx, index) {
                    final item = products.value[index];
                    return _ProductManagmentCard(
                      item: item,
                      onToggle: () => toggleProductStatus(item),
                      onDelete: () => confirmDelete(item),
                      onEdit: () =>
                          context.push('/merchant/products/${item['id']}'),
                      inventoryApi: ref.read(inventoryApiProvider),
                    );
                  },
                ),
    );
  }
}

class _ProductManagmentCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final VoidCallback onEdit;
  final InventoryApi inventoryApi;

  const _ProductManagmentCard({
    required this.item,
    required this.onToggle,
    required this.onDelete,
    required this.onEdit,
    required this.inventoryApi,
  });

  @override
  Widget build(BuildContext context) {
    final isHidden = item['isActive'] == false;
    final images = item['images'] as List?;
    final imageUrl = (images != null && images.isNotEmpty)
        ? images[0]
        : 'https://placehold.co/150x150/png';

    return Container(
      margin: EdgeInsets.only(bottom: 15.h),
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: isHidden ? Border.all(color: const Color(0xFFE2E8F0)) : null,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4))
        ],
      ),
      child: Opacity(
        opacity: isHidden ? 0.7 : 1.0,
        child: Row(
          children: [
            // Left: Actions & Toggle
            Column(
              children: [
                Switch.adaptive(
                  value: !isHidden,
                  onChanged: (val) => onToggle(),
                  activeTrackColor: const Color(0xFF22C55E),
                ),
                SizedBox(height: 5.h),
                Row(
                  children: [
                    // Quick Inventory Button
                    if (item['track_inventory'] == true)
                      IconButton(
                        onPressed: () async {
                          final result = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => InventoryQuickEditDialog(
                              productId: item['id'],
                              productName: item['name_ar'] ?? '',
                              currentStock: item['stock_quantity'] ?? 0,
                              inventoryApi: inventoryApi,
                            ),
                          );
                          // Refresh list if updated
                          if (result == true) onEdit(); // Trigger reload
                        },
                        icon: const HeroIcon(HeroIcons.archiveBox,
                            color: Color(0xFF3B82F6), size: 20),
                        constraints: const BoxConstraints(),
                        padding: EdgeInsets.zero,
                        tooltip: 'تحديث الكمية',
                      ),
                    if (item['track_inventory'] == true) SizedBox(width: 15.w),
                    IconButton(
                      onPressed: onDelete,
                      icon: const HeroIcon(HeroIcons.trash,
                          color: Color(0xFFEF4444), size: 20),
                      constraints: const BoxConstraints(),
                      padding: EdgeInsets.zero,
                    ),
                    SizedBox(width: 15.w),
                    IconButton(
                      onPressed: onEdit,
                      icon: const HeroIcon(HeroIcons.pencilSquare,
                          color: AppColors.primary500, size: 20),
                      constraints: const BoxConstraints(),
                      padding: EdgeInsets.zero,
                    ),
                  ],
                ),
              ],
            ),

            const Spacer(),

            // Middle: Info
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    item['name_ar'] ?? '',
                    style: GoogleFonts.cairo(
                        fontWeight: FontWeight.bold, fontSize: 14.sp),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                  ),
                  SizedBox(height: 4.h),
                  if (item['price'] != null)
                    Text(
                      "${item['price']} د.أ",
                      style: GoogleFonts.cairo(
                          color: AppColors.primary500,
                          fontWeight: FontWeight.bold,
                          fontSize: 14.sp),
                    )
                  else
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text("اسأل المتجر",
                            style: GoogleFonts.cairo(
                                fontSize: 12.sp, color: AppColors.primary500)),
                        SizedBox(width: 4.w),
                        const HeroIcon(HeroIcons.chatBubbleLeft,
                            size: 12, color: AppColors.primary500),
                      ],
                    ),
                  SizedBox(height: 8.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      // Stock Badge
                      if (item['track_inventory'] == true)
                        StockBadge(
                          stockQuantity: item['stock_quantity'] ?? 0,
                          threshold: item['low_stock_threshold'] ?? 5,
                          trackInventory: true,
                        ),
                      const Spacer(),
                      _SmallStat(
                          icon: HeroIcons.heart,
                          value:
                              "${item['interaction_stats']?['favorites'] ?? 0}"),
                      SizedBox(width: 12.w),
                      _SmallStat(
                          icon: HeroIcons.eye,
                          value: "${item['interaction_stats']?['views'] ?? 0}"),
                    ],
                  ),
                ],
              ),
            ),

            SizedBox(width: 15.w),

            // Right: Image
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12.r),
                  child: Image.network(
                    imageUrl,
                    width: 80,
                    height: 80,
                    fit: BoxFit.cover,
                  ),
                ),
                if (isHidden)
                  Positioned(
                    top: 5.h,
                    left: 5.w,
                    child: Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                      decoration: BoxDecoration(
                          color: const Color(0xFFEF4444),
                          borderRadius: BorderRadius.circular(8.r)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const HeroIcon(HeroIcons.eyeSlash,
                              size: 10, color: Colors.white),
                          SizedBox(width: 3.w),
                          Text("مخفي",
                              style: GoogleFonts.cairo(
                                  color: Colors.white,
                                  fontSize: 9.sp,
                                  fontWeight: FontWeight.bold)),
                        ],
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
}

class _SmallStat extends StatelessWidget {
  final HeroIcons icon;
  final String value;
  const _SmallStat({required this.icon, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
      decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(8.r)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value,
              style: GoogleFonts.cairo(
                  fontSize: 11.sp,
                  color: const Color(0xFF64748B),
                  fontWeight: FontWeight.bold)),
          SizedBox(width: 4.w),
          HeroIcon(icon, size: 12, color: const Color(0xFF64748B)),
        ],
      ),
    );
  }
}

class _EmptyProducts extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyProducts({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(40.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const HeroIcon(HeroIcons.archiveBox,
                size: 70, color: Color(0xFFCBD5E1)),
            SizedBox(height: 20.h),
            Text("لا توجد منتجات حالياً",
                style: GoogleFonts.cairo(
                    fontSize: 18.sp, fontWeight: FontWeight.bold)),
            SizedBox(height: 30.h),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onAdd,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary500,
                  padding: EdgeInsets.symmetric(vertical: 16.h),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r)),
                ),
                child: Text("إضافة أول منتج",
                    style: GoogleFonts.cairo(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
