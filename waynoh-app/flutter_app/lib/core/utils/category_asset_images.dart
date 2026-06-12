/// Bundled category images under `assets/images/categories/` (see [pubspec.yaml]).
/// Used by home and category tree so tiles stay consistent.
String _mainCategoryKey(String nameAr) {
  final t = nameAr.trim();
  if (t == 'اطفال') return 'أطفال';
  return t;
}

String? categoryLocalAssetPath(
  String nameAr, {
  String? parentAudience,
  String? mainCategoryNameAr,
}) {
  switch (mainCategoryNameAr) {
    case 'تجميل':
      return 'assets/images/categories/mekaup.jpg';
    case 'العطور':
      return 'assets/images/categories/berfeum.jpg';
    default:
      break;
  }

  const main = <String, String>{
    'نسائي': 'assets/images/categories/woman.jpg',
    'رجالي': 'assets/images/categories/man.jpg',
    'أطفال': 'assets/images/categories/kids.jpg',
    'العطور': 'assets/images/categories/berfeum.jpg',
    'تجميل': 'assets/images/categories/mekaup.jpg',
  };
  final mainKey = _mainCategoryKey(nameAr);
  if (main.containsKey(mainKey)) return main[mainKey];

  if (parentAudience == 'men') return _men[nameAr];
  if (parentAudience == 'women') return _women[nameAr];
  if (parentAudience == 'kids') {
    return _kids[mainKey] ?? _kids[nameAr] ?? _women[nameAr] ?? _men[nameAr];
  }
  return null;
}

const Map<String, String> _women = {
  'فستان': 'assets/images/categories/women/فستان.jpg',
  'تيشيرت': 'assets/images/categories/women/تيشيرت نسائي.jpg',
  'بنطلون': 'assets/images/categories/women/بنطال نسائي.jpg',
  'هودي': 'assets/images/categories/women/هودي نسائي.jpg',
  'جاكيت': 'assets/images/categories/women/جاكيت نسائي.jpg',
  'قميص': 'assets/images/categories/women/قميص نسائي.jpg',
  'معطف': 'assets/images/categories/women/معطف نسائي.jpg',
  'سويتر': 'assets/images/categories/women/سويتر نسائي.jpg',
  'حقيبة': 'assets/images/categories/women/حقيبه نسائيه.jpg',
  'حذاء كلاسيكي': 'assets/images/categories/women/حذاء كلاسيكي نسائي.jpg',
  'حذاء عالي': 'assets/images/categories/women/حذاء عالي نسائي.jpg',
  'ساعة': 'assets/images/categories/women/ساعة نسائيه.jpg',
  'نظارة': 'assets/images/categories/women/نظاره شمسية نسائيه.jpg',
  'خاتم': 'assets/images/categories/women/خاتم نسائي.jpg',
};

const Map<String, String> _men = {
  'تيشيرت': 'assets/images/categories/men/تيشيرت.jpg',
  'بنطلون': 'assets/images/categories/men/بنطلون.jpg',
  'هودي': 'assets/images/categories/men/هودي.jpg',
  'جاكيت': 'assets/images/categories/men/جاكيت.jpg',
  'قميص': 'assets/images/categories/men/قميص.jpg',
  'شورت': 'assets/images/categories/men/شورت.jpg',
  'معطف': 'assets/images/categories/men/معطف.jpg',
  'سويتر': 'assets/images/categories/men/سويتر.jpg',
  'حذاء رياضي': 'assets/images/categories/men/حذاء رياضي.jpg',
  'حذاء كلاسيكي': 'assets/images/categories/men/حذاء كلاسيكي.jpg',
  'شبشب': 'assets/images/categories/men/شبشب.jpg',
  'ساعة': 'assets/images/categories/men/ساعه.jpg',
  'نظارة': 'assets/images/categories/men/نضاره.jpg',
  'حزام': 'assets/images/categories/men/حزام.jpg',
};

/// Prefer women/men stock photos where kids-specific files are absent.
const Map<String, String> _kids = {
  'فستان': 'assets/images/categories/women/فستان.jpg',
  'تيشيرت': 'assets/images/categories/men/تيشيرت.jpg',
  'بنطلون': 'assets/images/categories/men/بنطلون.jpg',
  'هودي': 'assets/images/categories/men/هودي.jpg',
  'جاكيت': 'assets/images/categories/men/جاكيت.jpg',
  'شورت': 'assets/images/categories/men/شورت.jpg',
  'حذاء رياضي': 'assets/images/categories/men/حذاء رياضي.jpg',
  'شبشب': 'assets/images/categories/men/شبشب.jpg',
};
