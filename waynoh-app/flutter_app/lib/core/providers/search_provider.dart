import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'api_providers.dart';
import '../models/product_model.dart';
import '../models/store_model.dart';

final trendingSearchesProvider = FutureProvider.autoDispose<List<String>>((ref) async {
  final api = ref.read(apiClientProvider);
  try {
    final res = await api.get('/search/trending');
    if (res.data != null && res.data is Map && res.data['trending'] != null) {
      return List<String>.from(res.data['trending']);
    }
    if (res.data != null && res.data is List) {
      return List<String>.from(res.data);
    }
    return _getMockTrending();
  } catch (e) {
    return _getMockTrending();
  }
});

class SearchState {
  final bool isLoading;
  final List<Product> products;
  final List<Store> stores;
  final String? error;

  SearchState({
    this.isLoading = false,
    this.products = const [],
    this.stores = const [],
    this.error,
  });

  SearchState copyWith({
    bool? isLoading,
    List<Product>? products,
    List<Store>? stores,
    String? error,
  }) {
    return SearchState(
      isLoading: isLoading ?? this.isLoading,
      products: products ?? this.products,
      stores: stores ?? this.stores,
      error: error,
    );
  }
}

class SearchNotifier extends Notifier<SearchState> {
  int _requestSeq = 0;

  @override
  SearchState build() {
    return SearchState();
  }

  Future<void> search(
    String query, {
    String type = 'products',
    Map<String, dynamic>? filters,
  }) async {
    if (query.isEmpty) {
      state = SearchState();
      return;
    }

    final requestId = ++_requestSeq;
    state = state.copyWith(isLoading: true, error: null);
    final api = ref.read(apiClientProvider);

    try {
      if (type == 'products') {
        final res = await api.get(
          '/products',
          queryParameters: {
            'q': query,
            'limit': 40,
            if (filters != null) ...filters,
          },
        );
        final body = res.data;
        if (body is! Map) {
          if (requestId != _requestSeq) return;
          state = state.copyWith(
            isLoading: false,
            products: [],
            stores: [],
            error: 'استجابة غير متوقعة من الخادم.',
          );
          return;
        }
        final productsData = body['products'] as List? ?? [];
        final products = productsData.map((p) => Product.fromJson(p as Map<String, dynamic>)).toList();
        if (requestId != _requestSeq) return;
        state = state.copyWith(isLoading: false, products: products, stores: []);
      } else {
        final res = await api.get(
          '/stores',
          queryParameters: {
            'q': query,
            'limit': 40,
            if (filters != null) ...filters,
          },
        );
        final body = res.data;
        if (body is! Map) {
          if (requestId != _requestSeq) return;
          state = state.copyWith(
            isLoading: false,
            products: [],
            stores: [],
            error: 'استجابة غير متوقعة من الخادم.',
          );
          return;
        }
        final storesData = body['stores'] as List? ?? [];
        final stores = storesData.map((s) => Store.fromJson(s as Map<String, dynamic>)).toList();
        if (requestId != _requestSeq) return;
        state = state.copyWith(isLoading: false, products: [], stores: stores);
      }
    } catch (e) {
      // Mock fallback if API fails
      if (requestId != _requestSeq) return;
      state = state.copyWith(
        isLoading: false,
        products: [],
        stores: [],
        error: 'حدث خطأ في البحث. يُرجى المحاولة مرة أخرى.',
      );
    }
  }
}

final searchProvider = NotifierProvider<SearchNotifier, SearchState>(SearchNotifier.new);

// ─────────────────────────────────────────────────────────────────────────────
// CATEGORY PRODUCTS PROVIDER
// ─────────────────────────────────────────────────────────────────────────────

/// Parameters used to query products within a specific category + applied filters.
      class CategoryProductsParams {
  final String categoryName;
  final Map<String, dynamic> filters;
  final int page;
  final String? sort; // 'newest' | 'bestsellers' | null

  const CategoryProductsParams({
    required this.categoryName,
    this.filters = const {},
    this.page = 1,
    this.sort,
  });

  @override
  bool operator ==(Object other) =>
      other is CategoryProductsParams &&
      other.categoryName == categoryName &&
      other.filters.toString() == filters.toString() &&
      other.page == page &&
      other.sort == sort;

  @override
  int get hashCode =>
      categoryName.hashCode ^ filters.toString().hashCode ^ page.hashCode ^ sort.hashCode;
}

/// Fetches products filtered by [categoryName] and optional [filters] map.
/// Falls back to an empty list on API failure.
final categoryProductsProvider =
    FutureProvider.autoDispose.family<List<Product>, CategoryProductsParams>(
  (ref, params) async {
    final api = ref.read(apiClientProvider);
    try {
      const int pageSize = 20;
      final safePage = params.page < 1 ? 1 : params.page;
      final offset = (safePage - 1) * pageSize;
      final queryParams = <String, dynamic>{
        'limit': pageSize,
        'offset': offset,
        if (params.sort != null) 'sort': params.sort,
        ...params.filters,
      };

      // Map UI display category names to API query params:
      // - Main audiences: audience=women/men/kids (stored as English in products)
      // - Main categories: category=<Arabic> (stored as Arabic in products)
      // - Subcategories: clothing_type=<Arabic> (stored as Arabic in products)
      if (params.categoryName.isNotEmpty) {
        // Audience-based main categories → English values as stored in Firestore
        const audienceMap = <String, String>{
          'نسائي': 'women',
          'رجالي': 'men',
          'أطفال': 'kids',
          'اطفال': 'kids',
        };
        // Main category filter map — CORRECTED spellings matching Firestore
        const categoryMap = <String, String>{
          'العطور': 'العطور',
          'تجميل': 'تجميل',
          'ملابس': 'ملابس',
          'أحذية': 'أحذية',       // FIXED: was احذية (without hamza)
          'إكسسوارات': 'إكسسوارات', // FIXED: was اكسسوارات
          'هدايا': 'هدايا',
        };
        if (audienceMap.containsKey(params.categoryName)) {
          // e.g. نسائي → audience=women
          queryParams['audience'] = audienceMap[params.categoryName];
        } else if (categoryMap.containsKey(params.categoryName)) {
          // e.g. العطور → category=العطور
          queryParams['category'] = categoryMap[params.categoryName];
        } else {
          // Treat unknown UI category label as subcategory
          queryParams['clothing_type'] = params.categoryName;
        }
      }

      // Audience override from filter (when passing audience directly in filters map)
      // Already merged via ...params.filters above — no extra handling needed

      final res = await api.get('/products', queryParameters: queryParams);
      final data = res.data;
      final List raw =
          (data is Map ? (data['products'] ?? data['items'] ?? []) : data) as List;
      return raw.map((p) => Product.fromJson(p as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  },
);

List<String> _getMockTrending() {
  return [
    'شتوي',
    'فساتين',
    'أحذية رياضية',
    'حقائب نسائية',
    'عروض',
  ];
}
