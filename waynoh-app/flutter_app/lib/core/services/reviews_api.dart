import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../models/review_model.dart';
import 'api_client.dart';

class ReviewsApi {
  final ApiClient _client;

  ReviewsApi(this._client);

  /// Create a review for a delivered order
  Future<Map<String, dynamic>> createReview({
    required String orderId,
    required String productId,
    required String storeId,
    required int rating,
    String? comment,
    List<String>? images,
  }) async {
    try {
      final response = await _client.post('/reviews', data: {
        'order_id': orderId,
        'product_id': productId,
        'store_id': storeId,
        'rating': rating,
        if (comment != null && comment.isNotEmpty) 'comment': comment,
        if (images != null && images.isNotEmpty) 'images': images,
      });
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      final detail = e.response?.data is Map
          ? (e.response!.data as Map)['detail'] ?? 'فشل في إرسال التقييم'
          : 'فشل في إرسال التقييم';
      return {'success': false, 'detail': detail};
    } catch (e) {
      debugPrint('CREATE REVIEW ERROR: $e');
      return {'success': false, 'detail': 'حدث خطأ غير متوقع'};
    }
  }

  /// Get reviews for a product
  Future<List<Review>> getProductReviews(String productId,
      {int limit = 20, int offset = 0}) async {
    try {
      final response = await _client.get(
        '/reviews/product/$productId',
        queryParameters: {'limit': limit, 'offset': offset},
      );
      final data = response.data as Map<String, dynamic>;
      final list = (data['reviews'] as List?) ?? [];
      return list
          .map((r) => Review.fromJson(r as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('GET PRODUCT REVIEWS ERROR: $e');
      return [];
    }
  }

  /// Get reviews for a store
  Future<List<Review>> getStoreReviews(String storeId,
      {int limit = 20, int offset = 0}) async {
    try {
      final response = await _client.get(
        '/reviews/store/$storeId',
        queryParameters: {'limit': limit, 'offset': offset},
      );
      final data = response.data as Map<String, dynamic>;
      final list = (data['reviews'] as List?) ?? [];
      return list
          .map((r) => Review.fromJson(r as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('GET STORE REVIEWS ERROR: $e');
      return [];
    }
  }

  /// Get review stats for a store
  Future<ReviewStats?> getStoreReviewStats(String storeId) async {
    try {
      final response = await _client.get('/reviews/stats/$storeId');
      return ReviewStats.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      debugPrint('GET STORE REVIEW STATS ERROR: $e');
      return null;
    }
  }
}
