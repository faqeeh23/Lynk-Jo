// lib/core/data/data_sources/remote/store_remote_data_source.dart

import 'package:dio/dio.dart';
import '../../../exceptions/api_exception.dart';
import '../../../models/store_model.dart';
import '../../../services/api_client.dart';

abstract interface class StoreRemoteDataSource {
  Future<List<Store>> getStores({int? limit, int? offset, String? city, String? storeType, String? query, bool adminMode});
  Future<List<Store>> getTrendingStores({int limit});
  Future<Map<String, dynamic>> getStoreById(String storeId);
  Future<Map<String, dynamic>> toggleFollow(String storeId, {required String userId, required String action});
  Future<bool> checkIsFollowing(String storeId, String userId);
  Future<List<Map<String, dynamic>>> getStoreReviews(String storeId, {int limit, int offset});
  Future<Map<String, dynamic>> addReview({required String storeId, required double rating, required String orderId, required String productId, String? comment});
  Future<bool> hasUserReviewed(String storeId);
  Future<Map<String, dynamic>> updateReview({required String reviewId, double? rating, String? comment});
  Future<Map<String, dynamic>> getStoreAnalytics(String storeId);
  Future<void> trackStoreVisit(String storeId);
  Future<void> trackContactClick(String storeId, {String contactType});
  Future<void> trackProductView(String productId);
  Future<String> uploadReviewImage(List<int> bytes, String filename);

  Future<List<Map<String, String>>> getStoreSuggestions(String query,
      {int limit = 5});
}

class StoreRemoteDataSourceImpl implements StoreRemoteDataSource {
  const StoreRemoteDataSourceImpl(this._client);
  final ApiClient _client;

  @override
  Future<List<Store>> getStores({
    int? limit,
    int? offset,
    String? city,
    String? storeType,
    String? query,
    bool adminMode = false,
  }) async {
    try {
      final qp = <String, dynamic>{
        if (limit != null) 'limit': limit,
        if (offset != null) 'offset': offset,
        if (city != null) 'city': city,
        if (storeType != null) 'store_type': storeType,
        if (query != null) 'q': query,
        if (adminMode) 'admin_mode': true,
      };
      final res = await _client.get('/stores', queryParameters: qp);
      final data = res.data['stores'] ?? res.data as List;
      return (data as List).map((j) => Store.fromJson(j)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<List<Store>> getTrendingStores({int limit = 10}) async {
    try {
      final res = await _client.get('/stores/trending', queryParameters: {'limit': limit});
      final data = res.data['stores'] ?? res.data as List;
      return (data as List).map((j) => Store.fromJson(j)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<Map<String, dynamic>> getStoreById(String storeId) async {
    try {
      final res = await _client.get('/stores/$storeId');
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<Map<String, dynamic>> toggleFollow(String storeId, {required String userId, required String action}) async {
    try {
      final res = await _client.post('/stores/$storeId/follow', data: {
        'user_id': userId,
        'action': action,
      });
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<bool> checkIsFollowing(String storeId, String userId) async {
    try {
      final res = await _client.get(
        '/stores/$storeId/is-following',
        queryParameters: {'user_id': userId},
      );
      return res.data['is_following'] == true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getStoreReviews(String storeId, {int limit = 20, int offset = 0}) async {
    try {
      final res = await _client.get('/stores/$storeId/reviews', queryParameters: {'limit': limit, 'offset': offset});
      final data = res.data;
      if (data['success'] == true && data['reviews'] != null) {
        return List<Map<String, dynamic>>.from(data['reviews']);
      }
      return [];
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<Map<String, dynamic>> addReview({required String storeId, required double rating, required String orderId, required String productId, String? comment}) async {
    try {
      final res = await _client.post('/reviews', data: {
        'store_id': storeId,
        'order_id': orderId,
        'product_id': productId,
        'rating': rating.round(),
        if (comment != null && comment.isNotEmpty) 'comment': comment,
      });
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<bool> hasUserReviewed(String storeId) async {
    try {
      final res = await _client.get('/reviews/check', queryParameters: {'store_id': storeId});
      return res.data['has_reviewed'] == true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<Map<String, dynamic>> updateReview({required String reviewId, double? rating, String? comment}) async {
    try {
      final res = await _client.put('/reviews/$reviewId', data: {
        if (rating != null) 'rating': rating,
        if (comment != null) 'comment': comment,
      });
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<Map<String, dynamic>> getStoreAnalytics(String storeId) async {
    try {
      final res = await _client.get('/analytics/store/$storeId');
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<void> trackStoreVisit(String storeId) async {
    try {
      await _client.post('/analytics/track-visit/$storeId');
    } catch (_) {}
  }

  @override
  Future<void> trackContactClick(String storeId, {String contactType = 'whatsapp'}) async {
    try {
      await _client.post('/analytics/track-contact/$storeId', data: {'contact_type': contactType});
    } catch (_) {}
  }

  @override
  Future<void> trackProductView(String productId) async {
    try {
      await _client.post('/analytics/track-product-view/$productId');
    } catch (_) {}
  }

  @override
  Future<String> uploadReviewImage(List<int> bytes, String filename) async {
    try {
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(bytes, filename: filename),
      });
      final res = await _client.post('/reviews/upload-image', data: formData);
      return (res.data['url'] ?? '') as String;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<List<Map<String, String>>> getStoreSuggestions(String query,
      {int limit = 5}) async {
    try {
      final res = await _client.get('/stores/suggestions',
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
