// lib/features/merchant/data/repositories/merchant_repository_impl.dart

import 'dart:typed_data';
import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/exceptions/api_exception.dart';
import '../../domain/repositories/merchant_repository.dart';
import '../data_sources/merchant_remote_data_source.dart';

class MerchantRepositoryImpl implements MerchantRepository {
  const MerchantRepositoryImpl(this._remote);
  final MerchantRemoteDataSource _remote;

  @override
  Future<Either<Failure, Map<String, dynamic>>> getMyStore(
      String ownerUid) async {
    try {
      return Right(await _remote.getMyStore(ownerUid));
    } on ApiException catch (e) {
      if (e.statusCode == 404) {
        return Left(NoMerchantStoreFailure(e.arabicMessage));
      }
      if (e.statusCode == 401) return Left(UnauthorizedFailure());
      return Left(ServerFailure(e.arabicMessage, statusCode: e.statusCode));
    } catch (e) {
      return Left(UnexpectedFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> getStoreAnalytics(
          String storeId) =>
      _wrap(() => _remote.getStoreAnalytics(storeId));

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> getMyProducts(
          String storeId) =>
      _wrap(() => _remote.getMyProducts(storeId));

  @override
  Future<Either<Failure, Map<String, dynamic>>> updateStore(
    String storeId,
    Map<String, dynamic> data, {
    Uint8List? logoBytes,
    String? logoName,
    Uint8List? bannerBytes,
    String? bannerName,
  }) =>
      _wrap(() => _remote.updateStore(storeId, data,
          logoBytes: logoBytes,
          logoName: logoName,
          bannerBytes: bannerBytes,
          bannerName: bannerName));

  @override
  Future<Either<Failure, Map<String, dynamic>>> getSubscription(
          String storeId) =>
      _wrap(() => _remote.getSubscription(storeId));

  @override
  Future<Either<Failure, void>> renewSubscription(String storeId) =>
      _wrapVoid(() => _remote.renewSubscription(storeId));

  @override
  Future<Either<Failure, Map<String, dynamic>>> getProduct(String productId) =>
      _wrap(() => _remote.getProduct(productId));

  @override
  Future<Either<Failure, void>> addProduct(
    Map<String, dynamic> formFields, {
    Uint8List? imageBytes,
    String? imageName,
  }) =>
      _wrapVoid(() => _remote.addProduct(formFields,
          imageBytes: imageBytes, imageName: imageName));

  @override
  Future<Either<Failure, void>> addProductWithImages(
    Map<String, dynamic> formFields,
    List<({Uint8List bytes, String name})> images,
  ) =>
      _wrapVoid(() => _remote.addProductWithImages(formFields, images));

  @override
  Future<Either<Failure, void>> updateProduct(
    String productId,
    Map<String, dynamic> data, {
    Uint8List? imageBytes,
    String? imageName,
  }) =>
      _wrapVoid(() => _remote.updateProduct(productId, data,
          imageBytes: imageBytes, imageName: imageName));

  @override
  Future<Either<Failure, void>> updateProductWithImages(
    String productId,
    Map<String, dynamic> fields, {
    List<String> existingImageUrls = const [],
    List<({Uint8List bytes, String name})> newImages = const [],
  }) =>
      _wrapVoid(() => _remote.updateProductWithImages(productId, fields,
          existingImageUrls: existingImageUrls, newImages: newImages));

  @override
  Future<Either<Failure, void>> deleteProduct(String productId) =>
      _wrapVoid(() => _remote.deleteProduct(productId));

  @override
  Future<Either<Failure, void>> updateProductStatus(
          String productId, bool isActive) =>
      _wrapVoid(() => _remote.updateProductStatus(productId, isActive));

  @override
  Future<Either<Failure, void>> bulkUploadProducts(
          Uint8List fileBytes, String fileName) =>
      _wrapVoid(() => _remote.bulkUploadProducts(fileBytes, fileName));

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> getMerchantOrders(
          String storeId) =>
      _wrap(() => _remote.getMerchantOrders(storeId));

  @override
  Future<Either<Failure, Map<String, dynamic>>> getOrderDetails(
          String orderId) =>
      _wrap(() => _remote.getOrderDetails(orderId));

  @override
  Future<Either<Failure, void>> updateOrderStatus(
          String orderId, String status) =>
      _wrapVoid(() => _remote.updateOrderStatus(orderId, status));

  @override
  Future<Either<Failure, Map<String, dynamic>>> getDeliveryFees(
          String storeId) =>
      _wrap(() => _remote.getDeliveryFees(storeId));

  @override
  Future<Either<Failure, void>> updateDeliveryFees(
          String storeId, Map<String, dynamic> data) =>
      _wrapVoid(() => _remote.updateDeliveryFees(storeId, data));

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> getMyReviews(
          String storeId) =>
      _wrap(() => _remote.getMyReviews(storeId));

  @override
  Future<Either<Failure, void>> addReviewReply(
          String reviewId, String reply) =>
      _wrapVoid(() => _remote.addReviewReply(reviewId, reply));

  @override
  Future<Either<Failure, void>> deleteReviewReply(String reviewId) =>
      _wrapVoid(() => _remote.deleteReviewReply(reviewId));

  @override
  Future<Either<Failure, Map<String, dynamic>>> getInventory(
    String storeId, {
    int limit = 50,
    int offset = 0,
  }) =>
      _wrap(() => _remote.getInventory(storeId, limit: limit, offset: offset));

  @override
  Future<Either<Failure, void>> applyDiscount(
          List<String> productIds, Map<String, dynamic> discountData) =>
      _wrapVoid(() => _remote.applyDiscount(productIds, discountData));

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> getMessages(
          String storeId) =>
      _wrap(() => _remote.getMessages(storeId));

  @override
  Future<Either<Failure, Map<String, dynamic>>> getSentimentStats(
          String storeId) =>
      _wrap(() => _remote.getSentimentStats(storeId));

  // ── Helpers ───────────────────────────────────────────────────────────

  Future<Either<Failure, T>> _wrap<T>(Future<T> Function() fn) async {
    try {
      return Right(await fn());
    } on ApiException catch (e) {
      if (e.statusCode == 401) return Left(UnauthorizedFailure());
      if (e.statusCode == 404) return Left(NotFoundFailure(e.arabicMessage));
      return Left(ServerFailure(e.arabicMessage, statusCode: e.statusCode));
    } catch (e) {
      return Left(UnexpectedFailure(e.toString()));
    }
  }

  Future<Either<Failure, void>> _wrapVoid(Future<void> Function() fn) async {
    try {
      await fn();
      return const Right(null);
    } on ApiException catch (e) {
      if (e.statusCode == 401) return Left(UnauthorizedFailure());
      return Left(ServerFailure(e.arabicMessage, statusCode: e.statusCode));
    } catch (e) {
      return Left(UnexpectedFailure(e.toString()));
    }
  }
}
