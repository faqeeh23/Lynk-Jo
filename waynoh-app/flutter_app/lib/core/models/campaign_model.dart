// lib/core/models/campaign_model.dart

class Campaign {
  final String id;
  final String titleAr;
  final String? titleEn;
  final String? descriptionAr;
  final String? bannerUrl;
  final double? discountValue;
  final String? discountType; // 'percentage' or 'fixed'
  final String? code; // e.g. "SUMMER20"
  final DateTime? endDate;
  final bool isActive;

  Campaign({
    required this.id,
    required this.titleAr,
    this.titleEn,
    this.descriptionAr,
    this.bannerUrl,
    this.discountValue,
    this.discountType,
    this.code,
    this.endDate,
    this.isActive = true,
  });

  factory Campaign.fromJson(Map<String, dynamic> json) {
    return Campaign(
      id: json['id']?.toString() ?? '',
      titleAr: json['title_ar'] ?? json['title'] ?? '',
      titleEn: json['title_en'],
      descriptionAr: json['description_ar'] ?? json['description'],
      bannerUrl: json['banner_url'] ?? json['image_url'],
      discountValue: (json['discount_value'] ?? 0).toDouble(),
      discountType: json['discount_type'],
      code: json['code'],
      endDate: json['end_date'] != null ? DateTime.tryParse(json['end_date'].toString()) : null,
      isActive: json['is_active'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title_ar': titleAr,
      'title_en': titleEn,
      'description_ar': descriptionAr,
      'banner_url': bannerUrl,
      'discount_value': discountValue,
      'discount_type': discountType,
      'code': code,
      if (endDate != null) 'end_date': endDate!.toIso8601String(),
      'is_active': isActive,
    };
  }
}
