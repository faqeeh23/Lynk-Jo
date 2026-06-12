// lib/core/data/repositories/store_repository_impl.dart

import 'package:fpdart/fpdart.dart';
import '../../error/failures.dart';
import '../../exceptions/api_exception.dart';
import '../../models/store_model.dart';
import '../../domain/repositories/store_repository.dart';
import '../data_sources/remote/store_remote_data_source.dart';

class StoreRepositoryImpl implements StoreRepository {
  const StoreRepositoryImpl(this._remote);
  final StoreRemoteDataSource _remote;

  @override
  Future<Either<Failure, List<Store>>> getStores({
    int? limit, int? offset, String? city, String? storeType, String? query, bool adminMode = false,
  }) => _wrap(() => _remote.getStores(limit: limit, offset: offset, city: city, storeType: storeType, query: query, adminMode: adminMode));

  @override
  Future<Either<Failure, List<Store>>> getTrendingStores({int limit = 10}) =>
      _wrap(() => _remote.getTrendingStores(limit: limit));

  @override
  Future<Either<Failure, Map<String, dynamic>>> getStoreById(String storeId) =>
      _wrap(() => _remote.getStoreById(storeId));

  @override
  Future<Either<Failure, Map<String, dynamic>>> toggleFollow(
    String storeId, {
    required String userId,
    required String action,
  }) => _wrap(() => _remote.toggleFollow(storeId, userId: userId, action: action));

  @override
  Future<Either<Failure, bool>> checkIsFollowing(String storeId, String userId) =>
      _wrap(() => _remote.checkIsFollowing(storeId, userId));

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> getStoreReviews(String storeId, {int limit = 20, int offset = 0}) =>
      _wrap(() => _remote.getStoreReviews(storeId, limit: limit, offset: offset));

  @override
  Future<Either<Failure, Map<String, dynamic>>> addReview({
    required String storeId, required double rating, required String orderId, required String productId, String? comment,
  }) => _wrap(() => _remote.addReview(storeId: storeId, rating: rating, orderId: orderId, productId: productId, comment: comment));

  @override
  Future<Either<Failure, bool>> hasUserReviewed(String storeId) =>
      _wrap(() => _remote.hasUserReviewed(storeId));

  @override
  Future<Either<Failure, Map<String, dynamic>>> updateReview({required String reviewId, double? rating, String? comment}) =>
      _wrap(() => _remote.updateReview(reviewId: reviewId, rating: rating, comment: comment));

  @override
  Future<Either<Failure, Map<String, dynamic>>> getStoreAnalytics(String storeId) =>
      _wrap(() => _remote.getStoreAnalytics(storeId));

  @override
  Future<void> trackStoreVisit(String storeId) => _remote.trackStoreVisit(storeId);

  @override
  Future<void> trackContactClick(String storeId, {String contactType = 'whatsapp'}) =>
      _remote.trackContactClick(storeId, contactType: contactType);

  @override
  Future<void> trackProductView(String productId) =>
      _remote.trackProductView(productId);

  @override
  Future<Either<Failure, String>> uploadReviewImage(
          List<int> bytes, String filename) =>
      _wrap(() => _remote.uploadReviewImage(bytes, filename));

  @override
  Future<Either<Failure, List<Map<String, String>>>> getStoreSuggestions(
          String query, {int limit = 5}) =>
      _wrap(() => _remote.getStoreSuggestions(query, limit: limit));

  Future<Either<Failure, T>> _wrap<T>(Future<T> Function() fn) async {
    try {
      return Right(await fn());
    } on ApiException catch (e) {
      if (e.statusCode == 404) return Left(NotFoundFailure(e.arabicMessage));
      if (e.statusCode == 401) return Left(AuthFailure());
      return Left(ServerFailure(e.arabicMessage, statusCode: e.statusCode));
    } catch (e) {
      return Left(UnexpectedFailure(e.toString()));
    }
  }
}
