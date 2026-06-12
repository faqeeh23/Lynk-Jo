import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/product_model.dart';
import 'api_providers.dart';
import 'auth_provider.dart' show currentStoreIdProvider;

/// Parameters for filtering products
class ProductFilters {
  final String? shopId;
  final String? category;
  final String? audience;
  final String? city;
  final String? storeType;
  final String? query;
  final int? limit;

  const ProductFilters({
    this.shopId,
    this.category,
    this.audience,
    this.city,
    this.storeType,
    this.query,
    this.limit,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ProductFilters &&
        other.shopId == shopId &&
        other.category == category &&
        other.audience == audience &&
        other.city == city &&
        other.storeType == storeType &&
        other.query == query &&
        other.limit == limit;
  }

  @override
  int get hashCode =>
      Object.hash(shopId, category, audience, city, storeType, query, limit);
}

/// Provider for products list with filters
final productsProvider = FutureProvider.family<List<Product>, ProductFilters>(
  (ref, filters) async {
    final api = ref.watch(productsApiProvider);
    return api.getProducts(
      storeId: filters.shopId,
      category: filters.category,
      limit: filters.limit,
      filters: {
        if (filters.audience != null) 'audience': filters.audience,
        if (filters.city != null) 'city': filters.city,
        if (filters.storeType != null) 'store_type': filters.storeType,
        if (filters.query != null) 'q': filters.query,
      },
    );
  },
);

/// Provider for a single product by ID
final productDetailProvider = FutureProvider.family<Product?, String>(
  (ref, productId) async {
    final api = ref.watch(productsApiProvider);
    return api.getProductById(productId);
  },
);

/// Provider for similar products
final similarProductsProvider = FutureProvider.family<List<Product>, String>(
  (ref, productId) async {
    final api = ref.watch(productsApiProvider);
    return api.getSimilarProducts(productId);
  },
);

/// Provider for visual search results
class VisualSearchResult {
  final List<Product> products;
  final int count;
  final String? detectedCategory;
  final double confidence;

  VisualSearchResult({
    required this.products,
    required this.count,
    this.detectedCategory,
    this.confidence = 0.0,
  });
}

class VisualSearchResultsNotifier extends Notifier<VisualSearchResult?> {
  @override
  VisualSearchResult? build() => null;

  void set(VisualSearchResult? result) => state = result;
  void clear() => state = null;
}

final visualSearchResultsProvider =
    NotifierProvider<VisualSearchResultsNotifier, VisualSearchResult?>(() {
  return VisualSearchResultsNotifier();
});

/// Quick access to home page products (limited, newest first)
final homeProductsProvider = FutureProvider<List<Product>>((ref) async {
  final api = ref.watch(productsApiProvider);
  return api.getNewArrivals(limit: 20);
});

/// Provider for merchant's products
final merchantProductsProvider = FutureProvider<List<Product>>((ref) async {
  final storeId = ref.watch(currentStoreIdProvider);
  if (storeId == null) return [];

  final api = ref.watch(productsApiProvider);
  // include_inactive logic needs to be added to ProductsApi if missing
  // Assuming getProducts handles it via filters or new param
  return api.getProducts(storeId: storeId, filters: {'include_inactive': true});
});
