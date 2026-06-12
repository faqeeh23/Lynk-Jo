// lib/core/services/stores_api.dart
// Stores API Service - Centralized store operations

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../models/store_model.dart';
import '../exceptions/api_exception.dart';
import 'api_client.dart';

class StoresApi {
  final ApiClient _client;

  StoresApi(this._client);

  // ═══════════════════════════════════════════════════════════════════
  // GET STORES
  // ═══════════════════════════════════════════════════════════════════

  /// Get list of stores with optional filters
  Future<List<Store>> getStores({
    int? limit,
    int? offset,
    String? city,
    String? storeType,
    String? query,
    bool adminMode = false,
  }) async {
    try {
      final queryParams = <String, dynamic>{
        if (limit != null) 'limit': limit,
        if (offset != null) 'offset': offset,
        if (city != null) 'city': city,
        if (storeType != null) 'store_type': storeType,
        if (query != null) 'q': query,
        if (adminMode) 'admin_mode': true,
      };

      final response = await _client.get(
        '/stores',
        queryParameters: queryParams,
      );

      final List<dynamic> data = response.data['stores'] ?? response.data;
      return data.map((json) => Store.fromJson(json)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ أثناء تحميل المتاجر',
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // GET TRENDING STORES
  // ═══════════════════════════════════════════════════════════════════

  /// Get trending/popular stores
  Future<List<Store>> getTrendingStores({int limit = 10}) async {
    try {
      final response = await _client.get(
        '/stores/trending',
        queryParameters: {'limit': limit},
      );

      final List<dynamic> data = response.data['stores'] ?? response.data;
      return data.map((json) => Store.fromJson(json)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ أثناء تحميل المتاجر الرائجة',
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // GET STORE BY ID
  // ═══════════════════════════════════════════════════════════════════

  /// Get store details by ID
  Future<Map<String, dynamic>> getStoreById(String storeId) async {
    try {
      final response = await _client.get('/stores/$storeId');
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ أثناء تحميل تفاصيل المتجر',
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // FOLLOW OPERATIONS
  // ═══════════════════════════════════════════════════════════════════

  /// Toggle follow/unfollow store
  Future<Map<String, dynamic>> toggleFollow(String storeId,
      {required String userId}) async {
    try {
      final response = await _client.post(
        '/stores/$storeId/follow',
        data: {'user_id': userId},
      );

      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ في تحديث المتابعة',
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // STORE REVIEWS
  // ═══════════════════════════════════════════════════════════════════

  /// Get reviews for a store
  Future<List<Map<String, dynamic>>> getStoreReviews(
    String storeId, {
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      final response = await _client.get(
        '/stores/$storeId/reviews',
        queryParameters: {
          'limit': limit,
          'offset': offset,
        },
      );

      final data = response.data;
      if (data['success'] == true && data['reviews'] != null) {
        return List<Map<String, dynamic>>.from(data['reviews']);
      }
      return [];
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ أثناء تحميل التقييمات',
      );
    }
  }

  /// Add review to store (via the correct /reviews endpoint)
  /// Requires an order_id because backend validates the order belongs to the user
  Future<Map<String, dynamic>> addReview({
    required String storeId,
    required double rating,
    required String orderId,
    required String productId,
    String? comment,
  }) async {
    try {
      final response = await _client.post(
        '/reviews',
        data: {
          'store_id': storeId,
          'order_id': orderId,
          'product_id': productId,
          'rating': rating.round(), // backend expects int 1-5
          if (comment != null && comment.isNotEmpty) 'comment': comment,
        },
      );

      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ في إضافة التقييم',
      );
    }
  }

  /// Check if user has reviewed a store
  Future<bool> hasUserReviewed(String storeId) async {
    try {
      final response = await _client.get(
        '/reviews/check',
        queryParameters: {'store_id': storeId},
      );

      final data = response.data;
      return data['has_reviewed'] == true;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      return false;
    }
  }

  /// Update existing review
  Future<Map<String, dynamic>> updateReview({
    required String reviewId,
    double? rating,
    String? comment,
  }) async {
    try {
      final response = await _client.put(
        '/reviews/$reviewId',
        data: {
          if (rating != null) 'rating': rating,
          if (comment != null) 'comment': comment,
        },
      );

      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ في تحديث التقييم',
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // ANALYTICS
  // ═══════════════════════════════════════════════════════════════════

  /// Track store page visit
  Future<void> trackStoreVisit(String storeId) async {
    try {
      await _client.post('/analytics/track-visit/$storeId');
    } catch (e) {
      // Silent fail for analytics
      debugPrint('Failed to track store visit: $e');
    }
  }

  /// Track contact button click
  Future<void> trackContactClick(
    String storeId, {
    String contactType = 'whatsapp',
  }) async {
    try {
      await _client.post(
        '/analytics/track-contact/$storeId',
        data: {'contact_type': contactType},
      );
    } catch (e) {
      // Silent fail for analytics
      debugPrint('Failed to track contact click: $e');
    }
  }

  /// Track product view
  Future<void> trackProductView(String productId) async {
    try {
      await _client.post('/analytics/track-product-view/$productId');
    } catch (e) {
      // Silent fail for analytics
      debugPrint('Failed to track product view: $e');
    }
  }

  /// Get store analytics (merchant only)
  Future<Map<String, dynamic>> getStoreAnalytics(String storeId) async {
    try {
      final response = await _client.get('/analytics/store/$storeId');
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ أثناء تحميل التحليلات',
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // MERCHANT OPERATIONS (FUTURE)
  // ═══════════════════════════════════════════════════════════════════

  /// Create new store (merchant registration)
  Future<Map<String, dynamic>> createStore({
    required String name,
    required String category,
    String? description,
    String? phone,
    // Add more fields as needed
  }) async {
    try {
      final formData = FormData.fromMap({
        'name': name,
        'category': category,
        if (description != null) 'description': description,
        if (phone != null) 'phone': phone,
      });

      final response = await _client.post(
        '/stores',
        data: formData,
      );

      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ في إنشاء المتجر',
      );
    }
  }

  /// Full registration via `POST /stores` (multipart) — same contract as the admin portal.
  /// The logo is sent under the `image` field to match the FastAPI handler.
  Future<Map<String, dynamic>> createStoreRegistration({
    required Map<String, dynamic> fields,
    required Uint8List logoBytes,
    String? logoName,
    Uint8List? bannerBytes,
    String? bannerName,
  }) async {
    try {
      final formMap = <String, dynamic>{};
      for (final e in fields.entries) {
        if (e.value == null) continue;
        formMap[e.key] = e.value;
      }
      formMap['image'] = MultipartFile.fromBytes(
        logoBytes,
        filename: logoName ?? 'logo.jpg',
      );
      if (bannerBytes != null) {
        formMap['banner'] = MultipartFile.fromBytes(
          bannerBytes,
          filename: bannerName ?? 'banner.jpg',
        );
      }
      final response =
          await _client.post('/stores', data: FormData.fromMap(formMap));
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ في إنشاء المتجر',
      );
    }
  }

  /// Update store information (merchant only)
  Future<Map<String, dynamic>> updateStore({
    required String storeId,
    String? name,
    String? description,
    String? phone,
    Uint8List? logoBytes,
    String? logoName,
    Uint8List? bannerBytes,
    String? bannerName,
    // Add more fields as needed
  }) async {
    try {
      final formData = FormData.fromMap({
        if (name != null) 'name': name,
        if (description != null) 'description': description,
        if (phone != null) 'phone': phone,
        if (logoBytes != null)
          'logo': MultipartFile.fromBytes(
            logoBytes,
            filename: logoName ?? 'logo.jpg',
          ),
        if (bannerBytes != null)
          'banner': MultipartFile.fromBytes(
            bannerBytes,
            filename: bannerName ?? 'banner.jpg',
          ),
      });

      final response = await _client.put(
        '/stores/$storeId',
        data: formData,
      );

      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ في تحديث المتجر',
      );
    }
  }
}
