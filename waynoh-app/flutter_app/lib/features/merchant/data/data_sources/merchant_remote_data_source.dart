// lib/features/merchant/data/data_sources/merchant_remote_data_source.dart

import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../../../../core/exceptions/api_exception.dart';
import '../../../../core/services/api_client.dart';

abstract interface class MerchantRemoteDataSource {
  Future<Map<String, dynamic>> getMyStore(String ownerUid);
  Future<Map<String, dynamic>> getStoreAnalytics(String storeId);
  Future<List<Map<String, dynamic>>> getMyProducts(String storeId);
  Future<Map<String, dynamic>> updateStore(String storeId, Map<String, dynamic> data,
      {Uint8List? logoBytes, String? logoName, Uint8List? bannerBytes, String? bannerName});

  Future<Map<String, dynamic>> getSubscription(String storeId);
  Future<void> renewSubscription(String storeId);

  Future<Map<String, dynamic>> getProduct(String productId);
  Future<void> addProduct(Map<String, dynamic> formFields,
      {Uint8List? imageBytes, String? imageName});
  Future<void> addProductWithImages(Map<String, dynamic> formFields,
      List<({Uint8List bytes, String name})> images);
  Future<void> updateProduct(String productId, Map<String, dynamic> data,
      {Uint8List? imageBytes, String? imageName});
  Future<void> updateProductWithImages(
    String productId,
    Map<String, dynamic> fields, {
    List<String> existingImageUrls,
    List<({Uint8List bytes, String name})> newImages,
  });
  Future<void> deleteProduct(String productId);
  Future<void> updateProductStatus(String productId, bool isActive);
  Future<void> bulkUploadProducts(Uint8List fileBytes, String fileName);

  Future<List<Map<String, dynamic>>> getMerchantOrders(String storeId);
  Future<Map<String, dynamic>> getOrderDetails(String orderId);
  Future<void> updateOrderStatus(String orderId, String status);

  Future<Map<String, dynamic>> getDeliveryFees(String storeId);
  Future<void> updateDeliveryFees(String storeId, Map<String, dynamic> data);

  Future<List<Map<String, dynamic>>> getMyReviews(String storeId);
  Future<void> addReviewReply(String reviewId, String reply);
  Future<void> deleteReviewReply(String reviewId);

  Future<Map<String, dynamic>> getInventory(String storeId,
      {int limit, int offset});

  Future<void> applyDiscount(
      List<String> productIds, Map<String, dynamic> discountData);

  Future<List<Map<String, dynamic>>> getMessages(String storeId);

  Future<Map<String, dynamic>> getSentimentStats(String storeId);
}

// ─────────────────────────────────────────────────────────────────────────────

class MerchantRemoteDataSourceImpl implements MerchantRemoteDataSource {
  const MerchantRemoteDataSourceImpl(this._client);
  final ApiClient _client;

  // ── Helpers ───────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> _getMyStoreFromOwner(String ownerUid) async {
    try {
      final ownerRes = await _client.get('/stores/owner/$ownerUid');
      final storeData = ownerRes.data;
      if (storeData != null &&
          (storeData['store'] != null || storeData['id'] != null)) {
        return (storeData['store'] ?? storeData) as Map<String, dynamic>;
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        throw ApiException(
          message: 'Store not found for this owner',
          statusCode: 404,
          arabicMessage: 'لا يوجد متجر مرتبط بهذا الحساب',
        );
      }
      throw ApiException.fromDioError(e);
    }
    throw ApiException(
        message: 'Store not found', arabicMessage: 'لم يتم العثور على المتجر');
  }

  @override
  Future<Map<String, dynamic>> getMyStore(String ownerUid) =>
      _getMyStoreFromOwner(ownerUid);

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
  Future<List<Map<String, dynamic>>> getMyProducts(String storeId) async {
    try {
      final res = await _client.get('/products', queryParameters: {'shop_id': storeId});
      final data = (res.data['products'] ?? res.data) as List<dynamic>? ?? [];
      return data.cast<Map<String, dynamic>>();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<Map<String, dynamic>> updateStore(
    String storeId,
    Map<String, dynamic> data, {
    Uint8List? logoBytes,
    String? logoName,
    Uint8List? bannerBytes,
    String? bannerName,
  }) async {
    try {
      final hasFiles = logoBytes != null || bannerBytes != null;
      dynamic payload;
      if (hasFiles) {
        final map = Map<String, dynamic>.from(data);
        if (logoBytes != null) {
          map['image'] = MultipartFile.fromBytes(logoBytes, filename: logoName ?? 'logo.jpg');
        }
        if (bannerBytes != null) {
          map['banner'] = MultipartFile.fromBytes(bannerBytes, filename: bannerName ?? 'banner.jpg');
        }
        payload = FormData.fromMap(map);
      } else {
        payload = data;
      }
      final res = await _client.put('/stores/$storeId', data: payload);
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<Map<String, dynamic>> getSubscription(String storeId) async {
    try {
      final res = await _client.get('/stores/$storeId/subscription');
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<void> renewSubscription(String storeId) async {
    try {
      await _client.post('/stores/$storeId/renew');
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<Map<String, dynamic>> getProduct(String productId) async {
    try {
      final res = await _client.get('/products/$productId');
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<void> addProduct(
    Map<String, dynamic> formFields, {
    Uint8List? imageBytes,
    String? imageName,
  }) async {
    try {
      final map = Map<String, dynamic>.from(formFields);
      if (imageBytes != null) {
        map['image'] = MultipartFile.fromBytes(imageBytes, filename: imageName ?? 'product.jpg');
      }
      await _client.post('/products/add', data: FormData.fromMap(map));
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<void> addProductWithImages(
    Map<String, dynamic> formFields,
    List<({Uint8List bytes, String name})> images,
  ) async {
    try {
      final formData = FormData.fromMap(
          Map<String, dynamic>.from(formFields)
            ..removeWhere((_, v) => v == null));
      for (final img in images) {
        formData.files
            .add(MapEntry('images', MultipartFile.fromBytes(img.bytes, filename: img.name)));
      }
      await _client.post('/products/add', data: formData);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<void> updateProduct(
    String productId,
    Map<String, dynamic> data, {
    Uint8List? imageBytes,
    String? imageName,
  }) async {
    try {
      final hasFile = imageBytes != null;
      dynamic payload;
      if (hasFile) {
        final map = Map<String, dynamic>.from(data);
        map['image'] = MultipartFile.fromBytes(imageBytes, filename: imageName ?? 'product.jpg');
        payload = FormData.fromMap(map);
      } else {
        payload = data;
      }
      await _client.put('/products/$productId', data: payload);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<void> updateProductWithImages(
    String productId,
    Map<String, dynamic> fields, {
    List<String> existingImageUrls = const [],
    List<({Uint8List bytes, String name})> newImages = const [],
  }) async {
    try {
      if (newImages.isEmpty) {
        // Pure JSON update
        final payload = Map<String, dynamic>.from(fields);
        if (existingImageUrls.isNotEmpty) {
          payload['images'] = existingImageUrls;
        }
        await _client.put('/products/$productId', data: payload);
      } else {
        // Multipart update
        final formData = FormData.fromMap(
            Map<String, dynamic>.from(fields)
              ..removeWhere((_, v) => v == null));
        for (final url in existingImageUrls) {
          formData.fields.add(MapEntry('existing_images', url));
        }
        for (final img in newImages) {
          formData.files.add(MapEntry(
              'images', MultipartFile.fromBytes(img.bytes, filename: img.name)));
        }
        await _client.put('/products/$productId', data: formData);
      }
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<void> deleteProduct(String productId) async {
    try {
      await _client.delete('/products/$productId');
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<void> updateProductStatus(String productId, bool isActive) async {
    try {
      await _client.put('/products/$productId', data: {'isActive': isActive});
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<void> bulkUploadProducts(Uint8List fileBytes, String fileName) async {
    try {
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(fileBytes, filename: fileName),
      });
      await _client.post('/products/bulk-upload', data: formData);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getMerchantOrders(String storeId) async {
    try {
      final res = await _client.get('/orders/merchant/$storeId');
      final data = (res.data['orders'] ?? res.data) as List<dynamic>? ?? [];
      return data.cast<Map<String, dynamic>>();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<Map<String, dynamic>> getOrderDetails(String orderId) async {
    try {
      final res = await _client.get('/orders/$orderId');
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<void> updateOrderStatus(String orderId, String status) async {
    try {
      await _client.patch('/orders/$orderId/status', data: {'status': status});
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<Map<String, dynamic>> getDeliveryFees(String storeId) async {
    try {
      final res = await _client.get('/stores/$storeId/delivery-fees');
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<void> updateDeliveryFees(
      String storeId, Map<String, dynamic> data) async {
    try {
      await _client.put('/stores/$storeId/delivery-fees', data: data);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getMyReviews(String storeId) async {
    try {
      final res = await _client.get('/reviews/store/$storeId/mine');
      final data = (res.data['reviews'] ?? res.data) as List<dynamic>? ?? [];
      return data.cast<Map<String, dynamic>>();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<void> addReviewReply(String reviewId, String reply) async {
    try {
      await _client.post('/reviews/$reviewId/reply', data: {'reply': reply});
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<void> deleteReviewReply(String reviewId) async {
    try {
      await _client.delete('/reviews/$reviewId/reply');
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<Map<String, dynamic>> getInventory(String storeId,
      {int limit = 50, int offset = 0}) async {
    try {
      final res = await _client.get(
        '/products',
        queryParameters: {
          'shop_id': storeId,
          'inventory': true,
          'include_inactive': true,
          'limit': limit,
          'offset': offset,
        },
      );
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<void> applyDiscount(
      List<String> productIds, Map<String, dynamic> discountData) async {
    try {
      await Future.wait(
        productIds.map((id) => _client.put('/products/$id', data: discountData)),
      );
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getMessages(String storeId) async {
    try {
      final res = await _client.get('/stores/$storeId/messages');
      final data = (res.data['messages'] ?? res.data) as List<dynamic>? ?? [];
      return data.cast<Map<String, dynamic>>();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<Map<String, dynamic>> getSentimentStats(String storeId) async {
    try {
      final res = await _client.get('/reviews/sentiment-stats/$storeId');
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
