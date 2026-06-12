import '../models/category_model.dart';

/// Main / home UI categories we never show (still may exist in API / DB).
bool shouldHideHomeCategoryUi(String nameAr) {
  final n = nameAr.trim();
  if (n.isEmpty) return false;
  const hidden = <String>{
    'المنزل',
    'منزل',
    'مستلزمات المنزل',
    'المنزل والمعيشة',
    'Home',
    'home',
  };
  return hidden.contains(n);
}

// ── Home category hero images (HTTPS; work without local asset files) ──────

/// Glass / perfume bottles — neutral product photography.
const String kHomePerfumeCategoryImageUrl =
    'https://images.unsplash.com/photo-1541643600914-78b084683601?auto=format&fit=crop&w=400&q=80';

/// Kids fashion — friendly, clear at small circle size.
const String kHomeKidsCategoryImageUrl =
    'https://images.unsplash.com/photo-1503454537195-1dcabb73ffb9?auto=format&fit=crop&w=400&q=80';

/// Normalizes main category names for image + audience map lookups.
String homeMainCategoryKey(String nameAr) {
  final t = nameAr.trim();
  if (t == 'اطفال') return 'أطفال';
  if (t == 'عطور') return 'العطور';
  return t;
}

/// If the API tree has no "العطور" row, insert it for the home grid (4th position when possible).
List<Category> withHomePerfumeCategoryIfMissing(List<Category> categories) {
  final hasPerfume = categories.any((c) {
    final n = c.nameAr.trim();
    return n == 'العطور' || n == 'عطور';
  });
  if (hasPerfume) return categories;

  final perfume = Category(
    id: 'home_static_perfumes',
    nameAr: 'العطور',
    nameEn: 'Perfumes',
    iconUrl: kHomePerfumeCategoryImageUrl,
    order: 4,
  );
  final list = List<Category>.from(categories);
  const preferredIndex = 3;
  if (list.length > preferredIndex) {
    list.insert(preferredIndex, perfume);
  } else {
    list.add(perfume);
  }
  return list;
}
