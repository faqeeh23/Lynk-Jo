// lib/core/models/banner_model.dart
// Banner Model for promotional banners

class AppBanner {
  final String id;
  final String imageUrl;
  final String? linkUrl;
  final int order;
  final bool isActive;
  final DateTime createdAt;

  AppBanner({
    required this.id,
    required this.imageUrl,
    this.linkUrl,
    required this.order,
    this.isActive = true,
    required this.createdAt,
  });

  /// Create AppBanner from JSON (API response)
  factory AppBanner.fromJson(Map<String, dynamic> json) {
    return AppBanner(
      id: json['id']?.toString() ?? '',
      imageUrl: json['image_url'] ?? '',
      linkUrl: json['link_url'],
      order: json['order'] ?? 0,
      isActive: json['is_active'] ?? true,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  /// Convert AppBanner to JSON for API requests
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'image_url': imageUrl,
      'link_url': linkUrl,
      'order': order,
      'is_active': isActive,
      'created_at': createdAt.toIso8601String(),
    };
  }

  /// Copy with method for immutability
  AppBanner copyWith({
    String? id,
    String? imageUrl,
    String? linkUrl,
    int? order,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return AppBanner(
      id: id ?? this.id,
      imageUrl: imageUrl ?? this.imageUrl,
      linkUrl: linkUrl ?? this.linkUrl,
      order: order ?? this.order,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
