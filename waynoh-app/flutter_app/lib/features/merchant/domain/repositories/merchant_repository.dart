// lib/features/merchant/domain/repositories/merchant_repository.dart
// Abstract contract for all merchant-scoped operations.

import 'dart:typed_data';
import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failures.dart';

abstract interface class MerchantRepository {
  // ── Store / Dashboard ──────────────────────────────────────────────────
  Future<Either<Failure, Map<String, dynamic>>> getMyStore(String ownerUid);
  Future<Either<Failure, Map<String, dynamic>>> getStoreAnalytics(
      String storeId);
  Future<Either<Failure, List<Map<String, dynamic>>>> getMyProducts(
      String storeId);
  Future<Either<Failure, Map<String, dynamic>>> updateStore(
      String storeId, Map<String, dynamic> data,
      {Uint8List? logoBytes,
      String? logoName,
      Uint8List? bannerBytes,
      String? bannerName});

  // ── Subscription ──────────────────────────────────────────────────────
  Future<Either<Failure, Map<String, dynamic>>> getSubscription(
      String storeId);
  Future<Either<Failure, void>> renewSubscription(String storeId);

  // ── Products ──────────────────────────────────────────────────────────
  Future<Either<Failure, Map<String, dynamic>>> getProduct(String productId);
  Future<Either<Failure, void>> addProduct(Map<String, dynamic> formFields,
      {Uint8List? imageBytes, String? imageName});
  Future<Either<Failure, void>> addProductWithImages(
      Map<String, dynamic> formFields,
      List<({Uint8List bytes, String name})> images);
  Future<Either<Failure, void>> updateProduct(
      String productId, Map<String, dynamic> data,
      {Uint8List? imageBytes, String? imageName});
  Future<Either<Failure, void>> updateProductWithImages(
    String productId,
    Map<String, dynamic> fields, {
    List<String> existingImageUrls,
    List<({Uint8List bytes, String name})> newImages,
  });
  Future<Either<Failure, void>> deleteProduct(String productId);
  Future<Either<Failure, void>> updateProductStatus(
      String productId, bool isActive);
  Future<Either<Failure, void>> bulkUploadProducts(
      Uint8List fileBytes, String fileName);

  // ── Orders ────────────────────────────────────────────────────────────
  Future<Either<Failure, List<Map<String, dynamic>>>> getMerchantOrders(
      String storeId);
  Future<Either<Failure, Map<String, dynamic>>> getOrderDetails(
      String orderId);
  Future<Either<Failure, void>> updateOrderStatus(
      String orderId, String status);

  // ── Delivery Fees ─────────────────────────────────────────────────────
  Future<Either<Failure, Map<String, dynamic>>> getDeliveryFees(
      String storeId);
  Future<Either<Failure, void>> updateDeliveryFees(
      String storeId, Map<String, dynamic> data);

  // ── Reviews ───────────────────────────────────────────────────────────
  Future<Either<Failure, List<Map<String, dynamic>>>> getMyReviews(
      String storeId);
  Future<Either<Failure, void>> addReviewReply(
      String reviewId, String reply);
  Future<Either<Failure, void>> deleteReviewReply(String reviewId);

  // ── Inventory ─────────────────────────────────────────────────────────
  Future<Either<Failure, Map<String, dynamic>>> getInventory(
      String storeId, {int limit, int offset});

  // ── Offers ────────────────────────────────────────────────────────────
  Future<Either<Failure, void>> applyDiscount(
      List<String> productIds, Map<String, dynamic> discountData);

  // ── Messages ──────────────────────────────────────────────────────────
  Future<Either<Failure, List<Map<String, dynamic>>>> getMessages(
      String storeId);

  // ── Sentiment ─────────────────────────────────────────────────────────
  Future<Either<Failure, Map<String, dynamic>>> getSentimentStats(
      String storeId);
}
