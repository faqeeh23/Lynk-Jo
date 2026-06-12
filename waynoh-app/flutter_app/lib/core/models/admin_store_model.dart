// lib/core/models/admin_store_model.dart
// Simplified store model for admin management

class AdminStore {
  final String id;
  final String name;
  final String? logoUrl;
  final bool isFeatured;
  final String? featuredExpiry;
  final bool isExpired;
  final String? location;

  const AdminStore({
    required this.id,
    required this.name,
    this.logoUrl,
    this.isFeatured = false,
    this.featuredExpiry,
    this.isExpired = false,
    this.location,
  });

  factory AdminStore.fromJson(Map<String, dynamic> json) {
    return AdminStore(
      id: json['id'] as String,
      name: json['name'] as String? ?? json['name_ar'] as String? ?? 'متجر',
      logoUrl: json['logoUrl'] as String?,
      isFeatured: json['is_featured'] as bool? ?? false,
      featuredExpiry: json['featured_expiry'] as String?,
      isExpired: json['is_expired'] as bool? ?? false,
      location: json['location'] as String? ?? json['governorate'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'logoUrl': logoUrl,
      'is_featured': isFeatured,
      'featured_expiry': featuredExpiry,
      'is_expired': isExpired,
      'location': location,
    };
  }

  AdminStore copyWith({
    String? id,
    String? name,
    String? logoUrl,
    bool? isFeatured,
    String? featuredExpiry,
    bool? isExpired,
    String? location,
  }) {
    return AdminStore(
      id: id ?? this.id,
      name: name ?? this.name,
      logoUrl: logoUrl ?? this.logoUrl,
      isFeatured: isFeatured ?? this.isFeatured,
      featuredExpiry: featuredExpiry ?? this.featuredExpiry,
      isExpired: isExpired ?? this.isExpired,
      location: location ?? this.location,
    );
  }
}
