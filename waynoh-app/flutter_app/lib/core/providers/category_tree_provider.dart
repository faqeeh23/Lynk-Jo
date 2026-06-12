// lib/core/providers/category_tree_provider.dart
// Category tree providers — depend ONLY on [CategoryRepository].

import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/category_model.dart';
import '../utils/home_category_filters.dart';
import 'repository_providers.dart';

final mainCategoriesProvider =
    FutureProvider.autoDispose<List<Category>>((ref) async {
  final repo = ref.read(categoryRepositoryProvider);
  final result = await repo.getMainCategories();
  return result.fold(
    (_) => _getMockMainCategories(),
    (list) {
      if (list.isEmpty) return _getMockMainCategories();
      final filtered = list
          .where((c) => !shouldHideHomeCategoryUi(c.nameAr))
          .toList();
      if (filtered.isEmpty) return _getMockMainCategories();
      return filtered..sort((a, b) => a.order.compareTo(b.order));
    },
  );
});

final subCategoriesProvider =
    FutureProvider.family.autoDispose<List<Category>, String>(
        (ref, parentId) async {
  if (parentId.isEmpty) return [];
  final repo = ref.read(categoryRepositoryProvider);
  final result = await repo.getSubCategories(parentId);
  return result.fold(
    (_) => _getMockSubCategories(parentId),
    (list) {
      if (list.isEmpty) return _getMockSubCategories(parentId);
      return list..sort((a, b) => a.order.compareTo(b.order));
    },
  );
});

// ── UI selection state ────────────────────────────────────────────────────────

class SelectedMainCategoryNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void select(String? id) => state = id;
}

final selectedMainCategoryProvider =
    NotifierProvider<SelectedMainCategoryNotifier, String?>(
        SelectedMainCategoryNotifier.new);

// ── Fallback mock data ────────────────────────────────────────────────────────

List<Category> _getMockMainCategories() {
  return [
    Category(id: '1', nameAr: 'نسائي', nameEn: 'Women', order: 1),
    Category(id: '2', nameAr: 'رجالي', nameEn: 'Men', order: 2),
    Category(id: '3', nameAr: 'أطفال', nameEn: 'Kids', order: 3),
    Category(id: '4', nameAr: 'تجميل', nameEn: 'Beauty', order: 4),
    Category(id: '5', nameAr: 'العطور', nameEn: 'Perfumes', order: 5),
  ];
}

List<Category> _getMockSubCategories(String parentId) {
  switch (parentId) {
    case '1':
      return [
        Category(id: 'w1', nameAr: 'فستان', nameEn: 'Dress', iconUrl: 'assets/images/categories/women/فستان.jpg', order: 1),
        Category(id: 'w2', nameAr: 'تيشيرت', nameEn: 'T-Shirt', iconUrl: 'assets/images/categories/women/تيشيرت نسائي.jpg', order: 2),
        Category(id: 'w3', nameAr: 'بنطلون', nameEn: 'Pants', iconUrl: 'assets/images/categories/women/بنطال نسائي.jpg', order: 3),
        Category(id: 'w4', nameAr: 'هودي', nameEn: 'Hoodie', iconUrl: 'assets/images/categories/women/هودي نسائي.jpg', order: 4),
        Category(id: 'w5', nameAr: 'جاكيت', nameEn: 'Jacket', iconUrl: 'assets/images/categories/women/جاكيت نسائي.jpg', order: 5),
        Category(id: 'w6', nameAr: 'قميص', nameEn: 'Shirt', iconUrl: 'assets/images/categories/women/قميص نسائي.jpg', order: 6),
        Category(id: 'w7', nameAr: 'معطف', nameEn: 'Coat', iconUrl: 'assets/images/categories/women/معطف نسائي.jpg', order: 7),
        Category(id: 'w8', nameAr: 'سويتر', nameEn: 'Sweater', iconUrl: 'assets/images/categories/women/سويتر نسائي.jpg', order: 8),
        Category(id: 'w9', nameAr: 'حقيبة', nameEn: 'Bag', iconUrl: 'assets/images/categories/women/حقيبه نسائيه.jpg', order: 9),
        Category(id: 'w10', nameAr: 'حذاء كلاسيكي', nameEn: 'Classic Shoe', iconUrl: 'assets/images/categories/women/حذاء كلاسيكي نسائي.jpg', order: 10),
        Category(id: 'w11', nameAr: 'حذاء عالي', nameEn: 'High Heel', iconUrl: 'assets/images/categories/women/حذاء عالي نسائي.jpg', order: 11),
        Category(id: 'w12', nameAr: 'ساعة', nameEn: 'Watch', iconUrl: 'assets/images/categories/women/ساعة نسائيه.jpg', order: 12),
        Category(id: 'w13', nameAr: 'نظارة', nameEn: 'Glasses', iconUrl: 'assets/images/categories/women/نظاره شمسية نسائيه.jpg', order: 13),
        Category(id: 'w14', nameAr: 'خاتم', nameEn: 'Ring', iconUrl: 'assets/images/categories/women/خاتم نسائي.jpg', order: 14),
      ];
    case '2':
      return [
        Category(id: 'm1', nameAr: 'تيشيرت', nameEn: 'T-Shirt', order: 1),
        Category(id: 'm2', nameAr: 'هودي', nameEn: 'Hoodie', order: 2),
        Category(id: 'm3', nameAr: 'بنطلون', nameEn: 'Pants', order: 3),
        Category(id: 'm4', nameAr: 'شورت', nameEn: 'Shorts', order: 4),
        Category(id: 'm5', nameAr: 'جاكيت', nameEn: 'Jacket', order: 5),
        Category(id: 'm6', nameAr: 'قميص', nameEn: 'Shirt', order: 6),
        Category(id: 'm7', nameAr: 'معطف', nameEn: 'Coat', order: 7),
        Category(id: 'm8', nameAr: 'سويتر', nameEn: 'Sweater', order: 8),
        Category(id: 'm9', nameAr: 'حذاء رياضي', nameEn: 'Sneakers', order: 9),
        Category(id: 'm10', nameAr: 'حذاء كلاسيكي', nameEn: 'Classic Shoe', order: 10),
        Category(id: 'm11', nameAr: 'شبشب', nameEn: 'Slippers', order: 11),
        Category(id: 'm12', nameAr: 'ساعة', nameEn: 'Watch', order: 12),
        Category(id: 'm13', nameAr: 'نظارة', nameEn: 'Glasses', order: 13),
        Category(id: 'm14', nameAr: 'حزام', nameEn: 'Belt', order: 14),
      ];
    case '3':
      return [
        Category(id: 'k1', nameAr: 'تيشيرت', nameEn: 'T-Shirt', order: 1),
        Category(id: 'k2', nameAr: 'بنطلون', nameEn: 'Pants', order: 2),
        Category(id: 'k3', nameAr: 'هودي', nameEn: 'Hoodie', order: 3),
        Category(id: 'k4', nameAr: 'جاكيت', nameEn: 'Jacket', order: 4),
        Category(id: 'k5', nameAr: 'فستان', nameEn: 'Dress', order: 5),
        Category(id: 'k6', nameAr: 'شورت', nameEn: 'Shorts', order: 6),
        Category(id: 'k7', nameAr: 'حذاء رياضي', nameEn: 'Sneakers', order: 7),
        Category(id: 'k8', nameAr: 'شبشب', nameEn: 'Slippers', order: 8),
      ];
    case '4':
      return [
        Category(id: 'b1', nameAr: 'مكياج', nameEn: 'Makeup', order: 1),
        Category(id: 'b2', nameAr: 'عناية بالبشرة', nameEn: 'Skincare', order: 2),
        Category(id: 'b3', nameAr: 'عناية بالشعر', nameEn: 'Haircare', order: 3),
        Category(id: 'b4', nameAr: 'عطور', nameEn: 'Perfumes', order: 4),
      ];
    case '5':
      return [
        Category(id: 'p1', nameAr: 'عطر رجالي', nameEn: 'Men Perfume', order: 1),
        Category(id: 'p2', nameAr: 'عطر نسائي', nameEn: 'Women Perfume', order: 2),
        Category(id: 'p3', nameAr: 'عطر مختلط', nameEn: 'Unisex Perfume', order: 3),
        Category(id: 'p4', nameAr: 'عطر خفيف', nameEn: 'Light Perfume', order: 4),
      ];
    default:
      return [
        Category(id: 's1', nameAr: 'ملابس', nameEn: 'Clothing', order: 1),
        Category(id: 's2', nameAr: 'أحذية', nameEn: 'Shoes', order: 2),
        Category(id: 's3', nameAr: 'حقائب', nameEn: 'Bags', order: 3),
        Category(id: 's4', nameAr: 'إكسسوارات', nameEn: 'Accessories', order: 4),
      ];
  }
}
