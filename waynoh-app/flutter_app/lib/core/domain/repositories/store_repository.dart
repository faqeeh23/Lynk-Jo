// lib/core/domain/repositories/store_repository.dart
// Abstract contract for store data operations.

import 'package:fpdart/fpdart.dart';
import '../../error/failures.dart';
import '../../models/store_model.dart';

abstract interface class StoreRepository {
  Future<Either<Failure, List<Store>>> getStores({
    int? limit,
    int? offset,
    String? city,
    String? storeType,
    String? query,
    bool adminMode = false,
  });

  Future<Either<Failure, List<Store>>> getTrendingStores({int limit = 10});

  Future<Either<Failure, Map<String, dynamic>>> getStoreById(String storeId);

  Future<Either<Failure, Map<String, dynamic>>> toggleFollow(
    String storeId, {
    required String userId,
    required String action,
  });

  Future<Either<Failure, bool>> checkIsFollowing(
    String storeId,
    String userId,
  );

  Future<Either<Failure, List<Map<String, dynamic>>>> getStoreReviews(
    String storeId, {
    int limit = 20,
    int offset = 0,
  });

  Future<Either<Failure, Map<String, dynamic>>> addReview({
    required String storeId,
    required double rating,
    required String orderId,
    required String productId,
    String? comment,
  });

  Future<Either<Failure, bool>> hasUserReviewed(String storeId);

  Future<Either<Failure, Map<String, dynamic>>> updateReview({
    required String reviewId,
    double? rating,
    String? comment,
  });

  Future<Either<Failure, Map<String, dynamic>>> getStoreAnalytics(
      String storeId);

  Future<void> trackStoreVisit(String storeId);
  Future<void> trackContactClick(String storeId, {String contactType});
  Future<void> trackProductView(String productId);

  Future<Either<Failure, String>> uploadReviewImage(
      List<int> bytes, String filename);

  Future<Either<Failure, List<Map<String, String>>>> getStoreSuggestions(
    String query, {
    int limit = 5,
  });
}
