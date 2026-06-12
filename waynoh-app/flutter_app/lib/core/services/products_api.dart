import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../models/product_model.dart';
import '../exceptions/api_exception.dart';
import 'api_client.dart';

class ProductsApi {
  final ApiClient _client;

  ProductsApi(this._client);

  // ... (keep existing methods until visualSearch)

  // ═══════════════════════════════════════════════════════════════════
  // GET PRODUCTS
  // ═══════════════════════════════════════════════════════════════════

  /// Get list of products with optional filters
  Future<List<Product>> getProducts({
    int? limit,
    int? offset,
    String? category,
    String? storeId,
    Map<String, dynamic>? filters,
  }) async {
    try {
      final queryParams = <String, dynamic>{
        if (limit != null) 'limit': limit,
        if (offset != null) 'offset': offset,
        if (category != null) 'category': category,
        if (storeId != null) 'shop_id': storeId,
        if (filters != null) ...filters,
      };

      final response = await _client.get(
        '/products',
        queryParameters: queryParams,
      );

      final List<dynamic> data = response.data['products'] ?? response.data;
      return data.map((json) => Product.fromJson(json)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ أثناء تحميل المنتجات',
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // GET PRODUCT BY ID
  // ═══════════════════════════════════════════════════════════════════

  /// Get product details by ID
  Future<Product> getProductById(String id) async {
    try {
      debugPrint('🔍 getProductById: requesting /products/$id');
      final response = await _client.get('/products/$id');
      debugPrint('✅ getProductById: status=${response.statusCode}');
      // Backend returns {"success": true, "product": {...}}
      final data = response.data;
      debugPrint(
          '📦 getProductById: data keys=${data is Map ? data.keys.toList() : data.runtimeType}');
      final productData = data['product'] ?? data;
      debugPrint(
          '📦 getProductById: productData keys=${productData is Map ? productData.keys.toList() : productData.runtimeType}');
      final product = Product.fromJson(productData);
      debugPrint(
          '✅ getProductById: parsed product ${product.id} - ${product.nameAr}');
      return product;
    } on DioException catch (e) {
      debugPrint('❌ getProductById DioException: ${e.type} - ${e.message}');
      debugPrint('❌ Response: ${e.response?.statusCode} - ${e.response?.data}');
      throw ApiException.fromDioError(e);
    } catch (e, st) {
      debugPrint('❌ getProductById Exception: $e');
      debugPrint('❌ StackTrace: $st');
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ أثناء تحميل تفاصيل المنتج',
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // SEARCH PRODUCTS (TEXT)
  // ═══════════════════════════════════════════════════════════════════

  /// Search products by text query
  Future<List<Product>> searchProducts({
    required String query,
    Map<String, dynamic>? filters,
  }) async {
    try {
      final response = await _client.post(
        '/products/search',
        data: {
          'query': query,
          if (filters != null) 'filters': filters,
        },
      );

      final List<dynamic> data = response.data['results'] ?? response.data;
      return data.map((json) => Product.fromJson(json)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ أثناء البحث',
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // VISUAL SEARCH (IMAGE)
  // ═══════════════════════════════════════════════════════════════════

  /// Search products by image (Visual Search)
  Future<List<Product>> visualSearch({
    required Uint8List imageBytes,
    required String fileName,
    Map<String, dynamic>? filters,
  }) async {
    try {
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(
          imageBytes,
          filename: fileName,
        ),
        if (filters != null) 'filters': filters,
      });

      final response = await _client.post(
        '/search/visual',
        data: formData,
      );

      final List<dynamic> data = response.data['results'] ?? response.data;
      return data.map((json) => Product.fromJson(json)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ أثناء البحث بالصورة',
      );
    }
  }

  /// Visual search returning raw maps (preserves store_governorate, store_type, etc.)
  Future<List<Map<String, dynamic>>> visualSearchRaw({
    required Uint8List imageBytes,
    required String fileName,
  }) async {
    try {
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(
          imageBytes,
          filename: fileName,
        ),
      });

      final response = await _client.post(
        '/search/visual',
        data: formData,
      );

      final List<dynamic> data = response.data['results'] ?? [];
      return data.cast<Map<String, dynamic>>();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ أثناء البحث بالصورة',
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // GET TRENDING PRODUCTS
  // ═══════════════════════════════════════════════════════════════════

  /// Get trending/popular products
  Future<List<Product>> getTrendingProducts({int limit = 10}) async {
    try {
      final response = await _client.get(
        '/products/trending',
        queryParameters: {'limit': limit},
      );

      final List<dynamic> data = response.data['products'] ?? response.data;
      return data.map((json) => Product.fromJson(json)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ أثناء تحميل المنتجات الرائجة',
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // GET NEW ARRIVALS
  // ═══════════════════════════════════════════════════════════════════

  /// Get new arrival products
  Future<List<Product>> getNewArrivals({int limit = 10}) async {
    try {
      final response = await _client.get(
        '/products/new',
        queryParameters: {'limit': limit},
      );

      final List<dynamic> data = response.data['products'] ?? response.data;
      return data.map((json) => Product.fromJson(json)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ أثناء تحميل المنتجات الجديدة',
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // GET PRODUCT BY CODE
  // ═══════════════════════════════════════════════════════════════════

  /// Get product by unique product code (e.g., LNK-A3B7X2)
  Future<Product> getProductByCode(String code) async {
    try {
      final response = await _client.get('/products/code/$code');
      return Product.fromJson(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ في البحث عن المنتج',
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // SIMILAR PRODUCTS (AI)
  // ═══════════════════════════════════════════════════════════════════

  /// Get similar products based on AI embeddings
  Future<List<Product>> getSimilarProducts(
    String productId, {
    int limit = 5,
  }) async {
    try {
      final response = await _client.get(
        '/products/$productId/similar',
        queryParameters: {'limit': limit},
      );

      final data = response.data;
      final List<dynamic> products = data['similar_products'] ??
          data['products'] ??
          (data is List ? data : []);
      return products.map((json) => Product.fromJson(json)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ في تحميل المنتجات المشابهة',
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // COMPLETE THE LOOK
  // ═══════════════════════════════════════════════════════════════════

  /// Get complementary products (complete the look)
  Future<List<Product>> getCompleteTheLook(
    String productId, {
    int limit = 4,
  }) async {
    try {
      final response = await _client.get(
        '/products/$productId/complete-the-look',
        queryParameters: {'limit': limit},
      );

      final List<dynamic> data = response.data['products'] ?? response.data;
      return data.map((json) => Product.fromJson(json)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ في تحميل المنتجات المكملة',
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // OBJECT DETECTION (Visual Search Enhancement)
  // ═══════════════════════════════════════════════════════════════════

  /// Detect objects in image and return crop candidates
  Future<List<Map<String, dynamic>>> detectObjects(
    Uint8List imageBytes,
    String fileName,
  ) async {
    try {
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(
          imageBytes,
          filename: fileName,
        ),
      });

      final response = await _client.post(
        '/search/detect',
        data: formData,
      );

      final List<dynamic> data = response.data['detections'] ?? [];
      return data.map((d) => d as Map<String, dynamic>).toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ في تحليل الصورة',
      );
    }
  }
}
