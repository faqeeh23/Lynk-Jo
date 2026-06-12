import 'package:flutter/foundation.dart' hide Category;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'api_providers.dart';
import '../models/product_model.dart';
import '../models/store_model.dart';
import '../models/category_model.dart';
import '../models/announcement_model.dart';
import '../models/campaign_model.dart';
import '../services/hive_cache_service.dart'; // F16
import '../utils/home_category_filters.dart';

/// Helper to safely extract image URL from product data
String? _getImageUrl(Map<String, dynamic> p) {
  final images = p['images'];

  // Handle if images is a List
  if (images is List && images.isNotEmpty) {
    return images[0]?.toString();
  }

  // Handle if images is a String (single URL)
  if (images is String && images.isNotEmpty) {
    return images;
  }

  // Fallback to other image fields
  return p['image_url'] ?? p['thumbnail_url'];
}

/// Data class to hold all home screen data
class HomeData {
  final List<Store> stores;
  final List<Product> latestProducts;
  final List<Product> popularProducts;
  final List<Product> flashSales;
  final List<Product> allProducts;
  final Map<String, Store> storesMap;
  final List<Category> categories;
  final List<Announcement> announcements;
  final List<Campaign> campaigns;

  HomeData({
    required this.stores,
    required this.latestProducts,
    required this.popularProducts,
    required this.flashSales,
    required this.allProducts,
    required this.storesMap,
    required this.categories,
    required this.announcements,
    required this.campaigns,
  });
}

/// Provider for fetching and caching home screen data
final homeDataProvider = FutureProvider.autoDispose<HomeData>((ref) async {
  final api = ref.read(apiClientProvider);
  final cache = HiveCacheService(); // F16

  HomeData parse(List storesData, List productsData, List flashSalesData,
      List trendingData, List newArrivalsData, List categoriesData,
      List announcementsData, List campaignsData) {
    final parsedStores = storesData.map((s) {
      return Store(
        id: s['id']?.toString() ?? '',
        name: s['name_ar'] ?? s['name'] ?? '',
        category: s['category'] ?? 'عام',
        governorate: s['location'] ?? s['city'] ?? s['governorate'] ?? 'الأردن',
        rating: (s['rating'] ?? 0).toDouble(),
        followerCount: s['followers_count'] ?? s['followerCount'] ?? 0,
        bannerUrl: s['bannerUrl'] ?? s['banner'],
        logoUrl: s['logoUrl'] ?? s['logo'],
        isVerified: s['is_verified'] ?? s['isVerified'] ?? false,
        phone: s['phone'],
        lat: (s['latitude'] ?? s['lat'])?.toDouble(),
        lng: (s['longitude'] ?? s['lng'])?.toDouble(),
        storeType: s['store_type'],
      );
    }).toList();
    final storesMap = {for (var s in parsedStores) s.id: s};
    parsedStores.sort((a, b) => b.followerCount.compareTo(a.followerCount));
    final topStores = parsedStores.take(5).toList();

    final allProducts = productsData.map((p) {
      return Product(
        id: p['id']?.toString() ?? '',
        nameAr: p['name_ar'] ?? p['name'] ?? '',
        price: (p['price'] ?? 0).toDouble(),
        discountPercent: (p['discount_percent'] ?? 0).toDouble(),
        imageUrl: _getImageUrl(p),
        shopId: p['shop_id']?.toString() ?? '',
        isFavorite: p['is_favorite'] ?? false,
        views: (p['view_count'] ?? p['views'] ?? 0) is int
            ? (p['view_count'] ?? p['views'] ?? 0)
            : (p['view_count'] ?? p['views'] ?? 0).toInt(),
        createdAt: p['created_at'] != null
            ? DateTime.tryParse(p['created_at'].toString())
            : null,
      );
    }).toList();

    Product parseProduct(dynamic p) {
      if (p is Map<String, dynamic>) return Product.fromJson(p);
      return Product(
        id: p['id']?.toString() ?? '',
        nameAr: p['name_ar'] ?? p['name'] ?? '',
        price: (p['price'] ?? 0).toDouble(),
        discountPercent: (p['discount_percent'] ?? 0).toDouble(),
        imageUrl: _getImageUrl(p),
        shopId: p['shop_id']?.toString() ?? '',
        views: 0,
      );
    }

    final categoriesList = categoriesData
        .map((c) => Category.fromJson(c as Map<String, dynamic>))
        .where((c) => !shouldHideHomeCategoryUi(c.nameAr))
        .toList();
    categoriesList.sort((a, b) => a.order.compareTo(b.order));

    return HomeData(
      stores: topStores,
      latestProducts: newArrivalsData.map(parseProduct).toList(),
      popularProducts: trendingData.map(parseProduct).toList(),
      flashSales: flashSalesData.map(parseProduct).toList(),
      allProducts: allProducts,
      storesMap: storesMap,
      categories: categoriesList,
      announcements: announcementsData.map((a) => Announcement.fromJson(a)).where((a) => a.isActive).toList(),
      campaigns: campaignsData.map((c) => Campaign.fromJson(c)).where((c) => c.isActive).toList(),
    );
  }

  // Gracefully fetch endpoints that might not exist yet
  Future<List> safeFetchList(String path, {String? dataKey}) async {
    try {
      final res = await api.get(path);
      if (dataKey != null && res.data is Map && res.data.containsKey(dataKey)) {
        return res.data[dataKey] as List? ?? [];
      }
      if (res.data is List) return res.data as List;
      return [];
    } catch (_) {
      return [];
    }
  }

  try {
    final results = await Future.wait([
      api.get('/stores'),
      api.get('/products'),
      api.get('/products/flash-sales', queryParameters: {'limit': 10}),
      api.get('/products/trending', queryParameters: {'limit': 10}),
      api.get('/products/new', queryParameters: {'limit': 10}),
      safeFetchList('/categories', dataKey: 'categories'),
      safeFetchList('/announcements', dataKey: 'announcements'),
      safeFetchList('/campaigns', dataKey: 'campaigns'),
    ]);

    final storesData = (results[0] as dynamic).data['stores'] as List? ?? [];
    final productsData = (results[1] as dynamic).data['products'] as List? ?? [];
    final flashSalesData = (results[2] as dynamic).data['products'] as List? ?? [];
    final trendingData = (results[3] as dynamic).data['products'] as List? ?? [];
    final newArrivalsData = (results[4] as dynamic).data['products'] as List? ?? [];
    
    final categoriesData = results[5] as List;
    final announcementsData = results[6] as List;
    final campaignsData = results[7] as List;

    final homeData = parse(storesData, productsData, flashSalesData,
        trendingData, newArrivalsData, categoriesData, announcementsData, campaignsData);

    // F16: write to cache
    await cache.setList(
      CacheKeys.homeSections,
      [
        storesData,
        productsData,
        flashSalesData,
        trendingData,
        newArrivalsData,
        categoriesData,
        announcementsData,
        campaignsData,
      ],
      boxName: 'home',
      ttlSeconds: CacheTTL.home,
    );

    return homeData;
  } catch (e) {
    debugPrint('Error fetching home data: $e — trying cache...');

    // F16: fallback to cached data when offline
    final cached = await cache.getList(
      CacheKeys.homeSections,
      boxName: 'home',
    );
    if (cached != null && cached.length >= 5) { // Use >= 5 for backward compatibility with older cache
      return parse(
        cached[0] as List,
        cached[1] as List,
        cached[2] as List,
        cached[3] as List,
        cached[4] as List,
        cached.length > 5 ? cached[5] as List : [],
        cached.length > 6 ? cached[6] as List : [],
        cached.length > 7 ? cached[7] as List : [],
      );
    }

    rethrow;
  }
});
