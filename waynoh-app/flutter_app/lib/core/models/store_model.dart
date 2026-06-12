/// Store model for shop/merchant data
class Store {
  final String id;
  final String name;
  final String? nameAr;
  final String? description;
  final String? logoUrl;
  final String? bannerUrl;
  final String? phone;
  final String? whatsappPhone;
  final String? instagramLink;
  final String? facebookLink;
  final String? locationUrl;
  final String? governorate;
  final String? area;
  final String? category;
  final String? storeType;
  final double rating;
  final int followerCount;
  final int reviewsCount;
  final int pageVisits;
  final int contactClicks;
  final bool isVerified;
  final bool isActive;
  final Map<String, dynamic>? workingHours;
  final String? openingTime;
  final String? closingTime;
  final List<String>? deliveryCities;
  final String? ownerUid;
  final String? package; // 'standard' | 'premium' | 'enterprise'
  final DateTime? createdAt;
  // ── Location / map fields ────────────────────────────────────────────
  final double? lat;
  final double? lng;
  /// Client-side calculated distance from user's location (km).
  final double? distanceKm;

  Store({
    required this.id,
    required this.name,
    this.nameAr,
    this.description,
    this.logoUrl,
    this.bannerUrl,
    this.phone,
    this.whatsappPhone,
    this.instagramLink,
    this.facebookLink,
    this.locationUrl,
    this.governorate,
    this.area,
    this.category,
    this.storeType,
    this.rating = 0.0,
    this.followerCount = 0,
    this.reviewsCount = 0,
    this.pageVisits = 0,
    this.contactClicks = 0,
    this.isVerified = false,
    this.isActive = true,
    this.workingHours,
    this.openingTime,
    this.closingTime,
    this.deliveryCities,
    this.ownerUid,
    this.package,
    this.createdAt,
    this.lat,
    this.lng,
    this.distanceKm,
  });

  // ── Compatibility getters (bridge to store_card.dart naming) ─────────
  /// Alias for [followerCount].
  int get followers => followerCount;
  /// Alias for [bannerUrl].
  String? get coverUrl => bannerUrl;
  /// Alias for [governorate].
  String? get location => governorate;
  /// Whether this is an online-only store.
  bool get isOnline => storeType == 'online';

  /// Create Store from JSON (API response)
  factory Store.fromJson(Map<String, dynamic> json) {
    return Store(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? json['name_ar'] ?? '',
      nameAr: json['name_ar'],
      description: json['description'],
      logoUrl: json['logoUrl'] ?? json['logo'] ?? json['logo_url'],
      bannerUrl: json['bannerUrl'] ?? json['banner'] ?? json['cover_url'],
      phone: json['phone'],
      whatsappPhone: json['whatsapp_phone'],
      instagramLink: json['instagram_link'],
      facebookLink: json['facebook_link'],
      locationUrl: json['location_url'],
      governorate: json['governorate'] ?? json['location'],
      area: json['area'],
      category: json['category'],
      storeType: json['store_type'],
      rating: _parseDouble(json['rating'] ?? json['averageRating']),
      followerCount: json['followerCount'] ?? json['followersCount'] ?? 0,
      reviewsCount: json['reviewsCount'] ?? 0,
      pageVisits: json['page_visits'] ?? 0,
      contactClicks: json['contact_clicks'] ?? 0,
      isVerified: json['isVerified'] ?? json['is_verified'] ?? false,
      isActive: json['is_active'] ?? true,
      workingHours: json['working_hours'] as Map<String, dynamic>?,
      openingTime: json['opening_time'],
      closingTime: json['closing_time'],
      deliveryCities: (json['delivery_cities'] as List?)?.cast<String>(),
      ownerUid: json['owner_uid'],
      package: json['package'],
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      lat: _parseDouble(json['latitude'] ?? json['lat']),
      lng: _parseDouble(json['longitude'] ?? json['lng']),
    );
  }

  /// Convert Store to JSON for API requests
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'name_ar': nameAr,
      'description': description,
      'logoUrl': logoUrl,
      'bannerUrl': bannerUrl,
      'phone': phone,
      'whatsapp_phone': whatsappPhone,
      'instagram_link': instagramLink,
      'facebook_link': facebookLink,
      'location_url': locationUrl,
      'governorate': governorate,
      'area': area,
      'category': category,
      'store_type': storeType,
      'rating': rating,
      'followerCount': followerCount,
      'reviewsCount': reviewsCount,
      'isVerified': isVerified,
      'is_active': isActive,
      'working_hours': workingHours,
      'opening_time': openingTime,
      'closing_time': closingTime,
      'delivery_cities': deliveryCities,
      'owner_uid': ownerUid,
      'package': package,
    };
  }

  /// Create a copy with updated fields
  Store copyWith({
    String? name,
    String? description,
    String? logoUrl,
    String? bannerUrl,
    String? phone,
    String? whatsappPhone,
    String? governorate,
    bool? isVerified,
    bool? isActive,
    int? followerCount,
    double? lat,
    double? lng,
    double? distanceKm,
  }) {
    return Store(
      id: id,
      name: name ?? this.name,
      nameAr: nameAr,
      description: description ?? this.description,
      logoUrl: logoUrl ?? this.logoUrl,
      bannerUrl: bannerUrl ?? this.bannerUrl,
      phone: phone ?? this.phone,
      whatsappPhone: whatsappPhone ?? this.whatsappPhone,
      instagramLink: instagramLink,
      facebookLink: facebookLink,
      locationUrl: locationUrl,
      governorate: governorate ?? this.governorate,
      area: area,
      category: category,
      storeType: storeType,
      rating: rating,
      followerCount: followerCount ?? this.followerCount,
      reviewsCount: reviewsCount,
      pageVisits: pageVisits,
      contactClicks: contactClicks,
      isVerified: isVerified ?? this.isVerified,
      isActive: isActive ?? this.isActive,
      workingHours: workingHours,
      openingTime: openingTime,
      closingTime: closingTime,
      deliveryCities: deliveryCities,
      ownerUid: ownerUid,
      package: package,
      createdAt: createdAt,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      distanceKm: distanceKm ?? this.distanceKm,
    );
  }

  /// Helper to parse double from various types
  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  /// Get display location (governorate + area)
  String get displayLocation {
    if (area != null && area!.isNotEmpty) {
      return '$governorate - $area';
    }
    return governorate ?? 'الأردن';
  }

  /// Check if store is currently open
  bool get isOpen {
    if (!isActive) return false;

    final now = DateTime.now();

    // 1. Try specific working hours for today
    if (workingHours != null && workingHours!.isNotEmpty) {
      // Map Dart weekday (1=Mon, 7=Sun) to keys
      // Assuming keys are like 'monday', 'tuesday', etc. or 'mon', 'tue'
      final weekDays = [
        'monday',
        'tuesday',
        'wednesday',
        'thursday',
        'friday',
        'saturday',
        'sunday'
      ];
      final shortWeekDays = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];

      final dayIndex = now.weekday - 1; // 0-6
      final dayKey = weekDays[dayIndex];
      final shortDayKey = shortWeekDays[dayIndex];

      final todayHours = workingHours![dayKey] ?? workingHours![shortDayKey];

      if (todayHours != null) {
        // If it's a map with start/end
        if (todayHours is Map) {
          final start = todayHours['start'] ?? todayHours['open'];
          final end = todayHours['end'] ?? todayHours['close'];
          final isClosed =
              todayHours['is_closed'] == true || todayHours['closed'] == true;

          if (isClosed) return false;
          if (start != null && end != null) {
            return _isTimeInRange(start.toString(), end.toString(), now);
          }
        }
      }
    }

    // 2. Fallback to general opening/closing times
    if (openingTime != null && closingTime != null) {
      return _isTimeInRange(openingTime!, closingTime!, now);
    }

    // Default to closed if no hours defined, or open?
    // Usually if no hours are set, we might assume open or closed.
    // Given "isActive" is true, maybe open?
    // But to be safe, let's say true only if we have positive confirmation or if just generic active.
    // For now returning true if active and no specific hours restrictions found might be safer for business.
    return true;
  }

  /// Helper to check if current time is between start and end strings
  bool _isTimeInRange(String startStr, String endStr, DateTime now) {
    try {
      final startTime = _parseTime(startStr, now);
      final endTime = _parseTime(endStr, now);

      if (startTime == null || endTime == null) return false;

      // Handle overnight hours (e.g. 10 PM to 2 AM)
      if (endTime.isBefore(startTime)) {
        return now.isAfter(startTime) || now.isBefore(endTime);
      }

      return now.isAfter(startTime) && now.isBefore(endTime);
    } catch (e) {
      // If parsing fails, ignore
      return false;
    }
  }

  /// Helper to parse time string "HH:mm" or "h:mm a"
  DateTime? _parseTime(String timeStr, DateTime referenceDate) {
    try {
      // Remove whitespace and uppercase
      final cleanStr = timeStr.trim().toUpperCase();
      int hour = 0;
      int minute = 0;

      // Simple handling for "HH:mm"
      if (cleanStr.contains(':')) {
        final parts = cleanStr.split(':');
        if (parts.length >= 2) {
          hour = int.parse(parts[0]);
          final minutePart = parts[1];
          // Handle AM/PM if present
          if (minutePart.contains('PM') && hour < 12) {
            hour += 12;
            minute = int.parse(minutePart.replaceAll('PM', '').trim());
          } else if (minutePart.contains('AM') && hour == 12) {
            hour = 0;
            minute = int.parse(minutePart.replaceAll('AM', '').trim());
          } else {
            // Clean non-numeric
            final minClean = minutePart.replaceAll(RegExp(r'[^0-9]'), '');
            minute = int.parse(minClean);
          }
        }
      }

      return DateTime(
        referenceDate.year,
        referenceDate.month,
        referenceDate.day,
        hour,
        minute,
      );
    } catch (e) {
      return null;
    }
  }
}

/// Store analytics model
class StoreAnalytics {
  final int totalProducts;
  final int totalViews;
  final int totalOrders;
  final double totalRevenue;
  final int followers;
  final List<dynamic>? recentActivities;

  StoreAnalytics({
    this.totalProducts = 0,
    this.totalViews = 0,
    this.totalOrders = 0,
    this.totalRevenue = 0.0,
    this.followers = 0,
    this.recentActivities,
  });

  factory StoreAnalytics.fromJson(Map<String, dynamic> json) {
    return StoreAnalytics(
      totalProducts: json['total_products'] ?? 0,
      totalViews: json['total_views'] ?? 0,
      totalOrders: json['total_orders'] ?? 0,
      totalRevenue: (json['total_revenue'] ?? 0).toDouble(),
      followers: json['followers'] ?? 0,
      recentActivities: json['recent_activities'],
    );
  }
}
