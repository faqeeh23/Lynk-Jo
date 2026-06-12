// lib/core/models/category_model.dart
// Simple Category model without Freezed

class Category {
  final String id;
  final String nameAr;
  final String? nameEn;
  final String? descriptionAr;
  final String? descriptionEn;
  final String? iconUrl;
  final int order;
  final int priorityScore;
  final bool isActive;
  final int productCount;
  final String? createdAt;
  final String? updatedAt;

  Category({
    required this.id,
    required this.nameAr,
    this.nameEn,
    this.descriptionAr,
    this.descriptionEn,
    this.iconUrl,
    this.order = 0,
    this.priorityScore = 0,
    this.isActive = true,
    this.productCount = 0,
    this.createdAt,
    this.updatedAt,
  });

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: json['id'] as String,
      nameAr: json['name_ar'] as String,
      nameEn: json['name_en'] as String?,
      descriptionAr: json['description_ar'] as String?,
      descriptionEn: json['description_en'] as String?,
      iconUrl: json['icon_url'] as String?,
      order: json['order'] as int? ?? 0,
      priorityScore: json['priority_score'] as int? ?? 0,
      isActive: json['is_active'] as bool? ?? true,
      productCount: json['product_count'] as int? ?? 0,
      createdAt: json['created_at'] as String?,
      updatedAt: json['updated_at'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name_ar': nameAr,
      if (nameEn != null) 'name_en': nameEn,
      if (descriptionAr != null) 'description_ar': descriptionAr,
      if (descriptionEn != null) 'description_en': descriptionEn,
      if (iconUrl != null) 'icon_url': iconUrl,
      'order': order,
      'priority_score': priorityScore,
      'is_active': isActive,
      'product_count': productCount,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    };
  }
}

// For creating/updating categories
class CategoryInput {
  final String nameAr;
  final String? nameEn;
  final String? descriptionAr;
  final String? descriptionEn;
  final int order;
  final int priorityScore;
  final bool isActive;

  CategoryInput({
    required this.nameAr,
    this.nameEn,
    this.descriptionAr,
    this.descriptionEn,
    this.order = 0,
    this.priorityScore = 0,
    this.isActive = true,
  });

  Map<String, dynamic> toJson() {
    return {
      'name_ar': nameAr,
      if (nameEn != null) 'name_en': nameEn,
      if (descriptionAr != null) 'description_ar': descriptionAr,
      if (descriptionEn != null) 'description_en': descriptionEn,
      'order': order,
      'priority_score': priorityScore,
      'is_active': isActive,
    };
  }
}
