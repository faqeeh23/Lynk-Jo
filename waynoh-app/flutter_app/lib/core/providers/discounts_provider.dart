// lib/core/providers/discounts_provider.dart
// Provider for discounts grouped by store

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:dio/dio.dart';
import 'api_providers.dart';

// ─── Data model ──────────────────────────────────────────────────────────────

class DiscountProduct {
  final String id;
  final String name;
  final double price;
  final double discountPercent;
  final double discountedPrice;
  final String image;
  final String shopId;
  final String storeName;
  final String storeLogo;

  const DiscountProduct({
    required this.id,
    required this.name,
    required this.price,
    required this.discountPercent,
    required this.discountedPrice,
    required this.image,
    required this.shopId,
    required this.storeName,
    required this.storeLogo,
  });

  factory DiscountProduct.fromJson(Map<String, dynamic> j) {
    return DiscountProduct(
      id: j['id']?.toString() ?? '',
      name: j['name']?.toString() ?? '',
      price: _toDouble(j['price']),
      discountPercent: _toDouble(j['discount_percent']),
      discountedPrice: _toDouble(j['discounted_price']),
      image: j['image']?.toString() ?? '',
      shopId: j['shop_id']?.toString() ?? '',
      storeName: j['store_name']?.toString() ?? '',
      storeLogo: j['store_logo']?.toString() ?? '',
    );
  }

  static double _toDouble(dynamic v) {
    if (v == null) return 0;
    return double.tryParse(v.toString()) ?? 0;
  }
}

class StoreDiscounts {
  final String id;
  final String name;
  final String logo;
  final String banner;
  final double maxDiscount;
  final int totalOffers;
  final List<DiscountProduct> products;

  const StoreDiscounts({
    required this.id,
    required this.name,
    required this.logo,
    required this.banner,
    required this.maxDiscount,
    required this.totalOffers,
    required this.products,
  });

  factory StoreDiscounts.fromJson(Map<String, dynamic> j) {
    final rawProducts = j['products'] as List<dynamic>? ?? [];
    return StoreDiscounts(
      id: j['id']?.toString() ?? '',
      name: j['name']?.toString() ?? '',
      logo: j['logo']?.toString() ?? '',
      banner: j['banner']?.toString() ?? '',
      maxDiscount: double.tryParse(j['max_discount']?.toString() ?? '0') ?? 0,
      totalOffers: (j['total_offers'] as num?)?.toInt() ?? 0,
      products: rawProducts
          .map((e) => DiscountProduct.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

// ─── Provider ────────────────────────────────────────────────────────────────

final discountsProvider =
    FutureProvider.autoDispose<List<StoreDiscounts>>((ref) async {
  final client = ref.watch(apiClientProvider);
  try {
    final response = await client.get('/api/discounts/by-store');
    final raw = response.data['stores'] as List<dynamic>? ?? [];
    return raw
        .map((e) => StoreDiscounts.fromJson(e as Map<String, dynamic>))
        .toList();
  } on DioException catch (e) {
    throw Exception(e.response?.data?['detail'] ?? 'حدث خطأ في التحميل');
  }
});
