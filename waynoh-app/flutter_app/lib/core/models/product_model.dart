/// Product model for e-commerce items
library;
import 'package:flutter/foundation.dart';

// ═══════════════════════════════════════════════════════════════════
/// Type-safe enum for the audience/target field.
/// - [arabicName] is displayed to users and merchants in the UI.
/// - [dbValue]    is the canonical value stored in Firestore and sent to the API.
// ═══════════════════════════════════════════════════════════════════
enum TargetAudience {
  women('نسائي', 'women'),
  men('رجالي', 'men'),
  kids('أطفال', 'kids'),
  unisex('للجميع', 'unisex');

  final String arabicName;
  final String dbValue;

  const TargetAudience(this.arabicName, this.dbValue);

  /// Parse from any stored value — handles both legacy Arabic
  /// ('نسائي', 'رجالي', 'أطفال') and English ('women', 'men', 'kids', 'unisex').
  /// Falls back to [TargetAudience.unisex] for unknown / empty strings.
  static TargetAudience fromDb(String? raw) {
    if (raw == null || raw.isEmpty) return TargetAudience.unisex;
    final normalized = raw.trim().toLowerCase();
    // English canonical values
    for (final a in TargetAudience.values) {
      if (a.dbValue == normalized) return a;
    }
    // Legacy Arabic values stored in old documents
    const arabicMap = <String, TargetAudience>{
      'نسائي': TargetAudience.women,
      'رجالي': TargetAudience.men,
      'أطفال': TargetAudience.kids,
      'للجميع': TargetAudience.unisex,
      'unisex': TargetAudience.unisex,
    };
    return arabicMap[raw.trim()] ?? TargetAudience.unisex;
  }
}


/// Represents a specific variant of a product (e.g., Red/M with stock 10)
class ProductVariant {
  final String? color;
  final String? size;
  final int stock;
  final String? sku;

  ProductVariant({
    this.color,
    this.size,
    this.stock = 0,
    this.sku,
  });

  factory ProductVariant.fromJson(Map<String, dynamic> json) {
    return ProductVariant(
      color: json['color']?.toString(),
      size: json['size']?.toString(),
      stock: (json['stock'] ?? 0) is int
          ? json['stock'] ?? 0
          : (json['stock'] as num?)?.toInt() ?? 0,
      sku: json['sku']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        if (color != null) 'color': color,
        if (size != null) 'size': size,
        'stock': stock,
        if (sku != null) 'sku': sku,
      };

  /// Human readable label (e.g. "أحمر / M")
  String get label {
    final parts = <String>[];
    if (color != null && color!.isNotEmpty) parts.add(color!);
    if (size != null && size!.isNotEmpty) parts.add(size!);
    return parts.join(' / ');
  }

  bool get inStock => stock > 0;
}

class Product {
  final String id;
  final String nameAr;
  final String? nameEn;
  final String? description;
  final double price;
  final double? discountPercent;
  final String? discountStart;
  final String? discountEnd;
  final String? discountNote;
  final String shopId;
  final String? productCode; // SKU: LNK-XXXXXX
  final String? category;
  final String? categoryAi;
  final String? clothingType;
  final List<String> images;
  final String? imageUrl;
  final String? thumbnailUrl;
  final List<String>? sizes;
  final List<String>? colors;
  final String? audience; // 'رجالي' | 'نسائي' | 'أطفال' | 'unisex'
  final String? season;
  final String? quantity;
  final String? perfumeVolume;
  final bool isActive;
  final int views;
  final DateTime? createdAt;
  final bool isPhysicalStore;
  final bool isNewArrival;

  // Transient fields (not from API, computed locally)
  final bool isFavorite;
  final String? storeName;
  final String? storeLogo;
  final double? similarityScore;
  final List<ProductVariant>? variants;

  Product({
    required this.id,
    required this.nameAr,
    this.nameEn,
    this.description,
    required this.price,
    this.discountPercent,
    this.discountStart,
    this.discountEnd,
    this.discountNote,
    required this.shopId,
    this.productCode,
    this.category,
    this.categoryAi,
    this.clothingType,
    this.images = const [],
    this.imageUrl,
    this.thumbnailUrl,
    this.sizes,
    this.colors,
    this.audience,
    this.season,
    this.quantity,
    this.perfumeVolume,
    this.isActive = true,
    this.views = 0,
    this.createdAt,
    this.isPhysicalStore = false,
    this.isNewArrival = false,
    this.isFavorite = false,
    this.storeName,
    this.storeLogo,
    this.similarityScore,
    this.variants,
  });

  /// Create Product from JSON (API response)
  factory Product.fromJson(Map<String, dynamic> json) {
    try {
      // Parse images array
      List<String> imagesList = [];
      if (json['images'] != null && json['images'] is List) {
        imagesList = List<String>.from(
            (json['images'] as List).map((e) => e.toString()));
      }

      // Handle product_image fallback for favorites
      String? imageUrl;
      if (json['image_url'] != null) {
        imageUrl = json['image_url']?.toString();
      } else if (json['product_image'] != null) {
        imageUrl = json['product_image']?.toString();
      } else if (imagesList.isNotEmpty) {
        imageUrl = imagesList.first;
      }

      // Parse sizes (could be string or list)
      List<String>? sizesList;
      if (json['sizes'] != null) {
        if (json['sizes'] is List) {
          sizesList = List<String>.from(
              (json['sizes'] as List).map((e) => e.toString()));
        } else if (json['sizes'] is String &&
            (json['sizes'] as String).isNotEmpty) {
          sizesList = (json['sizes'] as String)
              .split(',')
              .map((e) => e.trim())
              .toList();
        }
      }

      // Parse colors (could be string or list)
      List<String>? colorsList;
      if (json['colors'] != null) {
        if (json['colors'] is List) {
          colorsList = List<String>.from(
              (json['colors'] as List).map((e) => e.toString()));
        } else if (json['colors'] is String &&
            (json['colors'] as String).isNotEmpty) {
          colorsList = (json['colors'] as String)
              .split(',')
              .map((e) => e.trim())
              .toList();
        }
      }

      // Product ID - handle both 'id' and 'product_id'
      String productId =
          json['id']?.toString() ?? json['product_id']?.toString() ?? '';

      // Product Name - handle both name_ar and product_name fallback
      String productName = json['name_ar']?.toString() ??
          json['product_name']?.toString() ??
          json['name']?.toString() ??
          '';

      // Product Price - handle both price and product_price
      double productPrice =
          _parseDouble(json['price'] ?? json['product_price']);

      // Shop ID - handle both shop_id directly
      String shopId = json['shop_id']?.toString() ?? '';

      return Product(
        id: productId,
        nameAr: productName,
        nameEn: json['name_en']?.toString(),
        description: json['description']?.toString(),
        price: productPrice,
        discountPercent: _parseDouble(json['discount_percent']),
        discountStart: json['discount_start']?.toString(),
        discountEnd: json['discount_end']?.toString(),
        discountNote: json['discount_note']?.toString(),
        shopId: shopId,
        productCode: json['product_code']?.toString(),
        category: json['category']?.toString(),
        categoryAi: json['category_ai']?.toString(),
        clothingType: json['clothing_type']?.toString(),
        images: imagesList,
        imageUrl: imageUrl,
        thumbnailUrl: json['thumbnail_url']?.toString(),
        sizes: sizesList,
        colors: colorsList,
        audience: json['audience']?.toString(),
        season: json['season']?.toString(),
        quantity: json['quantity']?.toString(),
        perfumeVolume: json['perfume_volume']?.toString(),
        isActive: _parseBool(json['isActive'] ?? json['is_active']),
        views: _parseInt(json['views'] ?? json['view_count']),
        createdAt: json['created_at'] != null || json['createdAt'] != null
            ? DateTime.tryParse(
                (json['created_at'] ?? json['createdAt']).toString())
            : null,
        isPhysicalStore: json['is_physical_store'] != null 
            ? _parseBool(json['is_physical_store']) 
            : json['store_type'] == 'physical',
        isNewArrival: json['is_new_arrival'] != null
            ? _parseBool(json['is_new_arrival'])
            : false,
        storeName: json['store_name']?.toString(),
        storeLogo: json['store_logo']?.toString(),
        isFavorite: _parseBool(json['is_favorite'] ?? json['isFavorite']),
        similarityScore: _parseDouble(json['similarity_score']),
        variants: json['variants'] != null && json['variants'] is List
            ? (json['variants'] as List)
                .map((v) => ProductVariant.fromJson(v as Map<String, dynamic>))
                .toList()
            : null,
      );
    } catch (e) {
      // Log the exact error and which product failed
      assert(() {
        // ignore: avoid_print
        debugPrint('❌ Product.fromJson FAILED for id=${json['id']}: $e');
        debugPrint('   JSON keys: ${json.keys.toList()}');
        json.forEach((k, v) {
          if (v is List) debugPrint('   LIST FIELD: $k type=${v.runtimeType}');
        });
        return true;
      }());
      rethrow;
    }
  }

  /// Convert Product to JSON for API requests
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name_ar': nameAr,
      'name_en': nameEn,
      'description': description,
      'price': price,
      'discount_percent': discountPercent,
      'discount_start': discountStart,
      'discount_end': discountEnd,
      'discount_note': discountNote,
      'shop_id': shopId,
      'product_code': productCode,
      'category': category,
      'category_ai': categoryAi,
      'clothing_type': clothingType,
      'images': images,
      'image_url': imageUrl,
      'thumbnail_url': thumbnailUrl,
      'sizes': sizes,
      'colors': colors,
      'audience': audience,
      'season': season,
      'quantity': quantity,
      'perfume_volume': perfumeVolume,
      'isActive': isActive,
      'is_physical_store': isPhysicalStore,
      'is_new_arrival': isNewArrival,
      if (variants != null)
        'variants': variants!.map((v) => v.toJson()).toList(),
    };
  }

  /// Create a copy with updated fields
  Product copyWith({
    String? nameAr,
    String? description,
    double? price,
    double? discountPercent,
    String? category,
    List<String>? images,
    List<String>? sizes,
    List<String>? colors,
    bool? isActive,
    bool? isPhysicalStore,
    bool? isNewArrival,
    bool? isFavorite,
    String? storeName,
    String? storeLogo,
    List<ProductVariant>? variants,
  }) {
    return Product(
      id: id,
      nameAr: nameAr ?? this.nameAr,
      nameEn: nameEn,
      description: description ?? this.description,
      price: price ?? this.price,
      discountPercent: discountPercent ?? this.discountPercent,
      discountStart: discountStart,
      discountEnd: discountEnd,
      discountNote: discountNote,
      shopId: shopId,
      productCode: productCode,
      category: category ?? this.category,
      categoryAi: categoryAi,
      clothingType: clothingType,
      images: images ?? this.images,
      imageUrl: imageUrl,
      thumbnailUrl: thumbnailUrl,
      sizes: sizes ?? this.sizes,
      colors: colors ?? this.colors,
      audience: audience,
      season: season,
      quantity: quantity,
      perfumeVolume: perfumeVolume,
      isActive: isActive ?? this.isActive,
      views: views,
      createdAt: createdAt,
      isPhysicalStore: isPhysicalStore ?? this.isPhysicalStore,
      isNewArrival: isNewArrival ?? this.isNewArrival,
      isFavorite: isFavorite ?? this.isFavorite,
      storeName: storeName ?? this.storeName,
      storeLogo: storeLogo ?? this.storeLogo,
      variants: variants ?? this.variants,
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

  /// Helper to parse int from various types (Firestore may return doubles)
  static int _parseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  /// Helper to parse bool from various types
  static bool _parseBool(dynamic value) {
    if (value == null) return false;
    if (value is bool) return value;
    if (value is String) return value.toLowerCase() == 'true';
    if (value is int) return value != 0;
    return false;
  }

  /// Calculate discounted price
  double get discountedPrice {
    if (discountPercent == null || discountPercent == 0) return price;
    return price * (1 - discountPercent! / 100);
  }

  /// Check if product has an active discount
  bool get hasDiscount => discountPercent != null && discountPercent! > 0;

  /// Get primary display image (thumbnail preferred, then first image)
  String get displayImage {
    return thumbnailUrl ??
        imageUrl ??
        (images.isNotEmpty ? images.first : 'https://placehold.co/300x300/png');
  }

  /// Get high-res image for detail view
  String get detailImage {
    return imageUrl ??
        (images.isNotEmpty ? images.first : 'https://placehold.co/600x600/png');
  }

  // ═══════════════════════════════════════════════════════════════════
  // COMPATIBILITY GETTERS
  // ═══════════════════════════════════════════════════════════════════
  // These getters provide backward compatibility with UI code that expects
  // different field names

  /// Alias for nameAr for backward compatibility
  String get name => nameAr;

  /// Alias for shopId for backward compatibility
  String? get storeId => shopId;

  /// Check if a specific variant combination is in stock
  /// Returns true if: no variants defined (legacy product), or matching variant has stock > 0
  bool isVariantInStock({String? color, String? size}) {
    if (variants == null || variants!.isEmpty) {
      // Legacy product: check flat quantity
      final qty = int.tryParse(quantity ?? '') ?? 0;
      return quantity == null || qty > 0;
    }
    // Find matching variant
    for (final v in variants!) {
      final colorMatch = (color == null || color.isEmpty || v.color == color);
      final sizeMatch = (size == null || size.isEmpty || v.size == size);
      if (colorMatch && sizeMatch) {
        return v.inStock;
      }
    }
    return false;
  }

  /// Get stock for a specific variant
  int getVariantStock({String? color, String? size}) {
    if (variants == null || variants!.isEmpty) {
      return int.tryParse(quantity ?? '') ?? 0;
    }
    for (final v in variants!) {
      final colorMatch = (color == null || color.isEmpty || v.color == color);
      final sizeMatch = (size == null || size.isEmpty || v.size == size);
      if (colorMatch && sizeMatch) {
        return v.stock;
      }
    }
    return 0;
  }
}
