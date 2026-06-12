// lib/core/data/data_sources/remote/product_remote_data_source.dart
// Raw API calls for product data. Returns domain model types.

import 'package:dio/dio.dart';
import '../../../exceptions/api_exception.dart';
import '../../../models/product_model.dart';
import '../../../models/category_model.dart';
import '../../../services/api_client.dart';

abstract interface class ProductRemoteDataSource {
  Future<List<Product>> getProducts({
    int? limit,
    int? offset,
    String? category,
    String? storeId,
    Map<String, dynamic>? filters,
  });

  Future<Product> getProductById(String id);

  Future<Product> getProductByCode(String code);

  Future<List<Product>> searchProducts({
    required String query,
    Map<String, dynamic>? filters,
  });

  Future<List<Product>> getTrendingProducts({int limit = 10});

  Future<List<Product>> getNewArrivals({int limit = 10});

  Future<List<Product>> getFlashSales({int limit = 10});

  Future<List<Product>> getSimilarProducts(String productId, {int limit = 5});

  Future<List<Product>> getCompleteTheLook(String productId, {int limit = 4});

  Future<bool> getNotifyMeStatus(String productId);
  Future<void> subscribeNotifyMe(String productId);
  Future<void> unsubscribeNotifyMe(String productId);
  Future<List<Map<String, String>>> getSuggestions(String query, {int limit});
}

abstract interface class CategoryRemoteDataSource {
  Future<List<Category>> getCategories();
  Future<List<Category>> getMainCategories();
  Future<List<Category>> getSubCategories(String parentId);
}

// ─── Implementations ─────────────────────────────────────────────────────────

class ProductRemoteDataSourceImpl implements ProductRemoteDataSource {
  const ProductRemoteDataSourceImpl(this._client);
  final ApiClient _client;

  @override
  Future<List<Product>> getProducts({
    int? limit,
    int? offset,
    String? category,
    String? storeId,
    Map<String, dynamic>? filters,
  }) async {
    try {
      final qp = <String, dynamic>{
        if (limit != null) 'limit': limit,
        if (offset != null) 'offset': offset,
        if (category != null) 'category': category,
        if (storeId != null) 'shop_id': storeId,
        if (filters != null) ...filters,
      };
      final res = await _client.get('/products', queryParameters: qp);
      final data = res.data['products'] ?? res.data as List;
      return (data as List).map((j) => Product.fromJson(j)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<Product> getProductById(String id) async {
    try {
      final res = await _client.get('/products/$id');
      final data = res.data['product'] ?? res.data;
      return Product.fromJson(data);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<Product> getProductByCode(String code) async {
    try {
      final res = await _client.get('/products/code/$code');
      return Product.fromJson(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<List<Product>> searchProducts({
    required String query,
    Map<String, dynamic>? filters,
  }) async {
    try {
      final res = await _client.post('/products/search', data: {
        'query': query,
        if (filters != null) 'filters': filters,
      });
      final data = res.data['results'] ?? res.data as List;
      return (data as List).map((j) => Product.fromJson(j)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<List<Product>> getTrendingProducts({int limit = 10}) async {
    try {
      final res = await _client.get('/products/trending',
          queryParameters: {'limit': limit});
      final data = res.data['products'] ?? res.data as List;
      return (data as List).map((j) => Product.fromJson(j)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<List<Product>> getNewArrivals({int limit = 10}) async {
    try {
      final res = await _client.get('/products/new',
          queryParameters: {'limit': limit});
      final data = res.data['products'] ?? res.data as List;
      return (data as List).map((j) => Product.fromJson(j)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<List<Product>> getFlashSales({int limit = 10}) async {
    try {
      final res = await _client.get('/products/flash-sales',
          queryParameters: {'limit': limit});
      final data = res.data['products'] ?? res.data as List;
      return (data as List).map((j) => Product.fromJson(j)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<List<Product>> getSimilarProducts(String productId,
      {int limit = 5}) async {
    try {
      final res = await _client.get('/products/$productId/similar',
          queryParameters: {'limit': limit});
      final data = res.data['similar_products'] ??
          res.data['products'] ??
          (res.data is List ? res.data : []);
      return (data as List).map((j) => Product.fromJson(j)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<List<Product>> getCompleteTheLook(String productId,
      {int limit = 4}) async {
    try {
      final res = await _client.get('/products/$productId/complete-the-look',
          queryParameters: {'limit': limit});
      final data = res.data['products'] ?? res.data as List;
      return (data as List).map((j) => Product.fromJson(j)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<bool> getNotifyMeStatus(String productId) async {
    try {
      final res =
          await _client.get('/products/$productId/notify-me/status');
      return res.data['subscribed'] == true;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<void> subscribeNotifyMe(String productId) async {
    try {
      await _client.post('/products/$productId/notify-me');
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<void> unsubscribeNotifyMe(String productId) async {
    try {
      await _client.delete('/products/$productId/notify-me');
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<List<Map<String, String>>> getSuggestions(String query,
      {int limit = 5}) async {
    try {
      final res = await _client.get('/products/suggestions',
          queryParameters: {'q': query, 'limit': limit});
      final body = res.data;
      if (body is! Map) {
        return [];
      }
      final raw = body['suggestions'] as List? ?? [];
      return raw.map<Map<String, String>>((e) {
        if (e is Map) {
          return {
            'text': (e['text'] ?? '').toString(),
            'highlighted': (e['highlighted'] ?? e['text'] ?? '').toString(),
          };
        }
        final s = e.toString();
        return {'text': s, 'highlighted': s};
      }).toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}

class CategoryRemoteDataSourceImpl implements CategoryRemoteDataSource {
  const CategoryRemoteDataSourceImpl(this._client);
  final ApiClient _client;

  List<Category> _parseList(dynamic res) {
    final data = (res is Map && (res).containsKey('categories'))
        ? res['categories']
        : (res is List ? res : []);
    return (data as List)
        .map((j) => Category.fromJson(j as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<Category>> getCategories() async {
    try {
      final res = await _client.get('/categories');
      return _parseList(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<List<Category>> getMainCategories() async {
    try {
      final res = await _client.get('/categories/main');
      return _parseList(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<List<Category>> getSubCategories(String parentId) async {
    try {
      final res = await _client.get('/categories/$parentId/sub');
      return _parseList(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
