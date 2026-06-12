import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../models/product_model.dart';
import '../exceptions/api_exception.dart';
import 'api_client.dart';

class ProductsMerchantApi {
  final ApiClient _client;

  ProductsMerchantApi(this._client);

  // ═══════════════════════════════════════════════════════════════════
  // CREATE PRODUCT (Merchant)
  // ═══════════════════════════════════════════════════════════════════

  /// Create a new product
  Future<Map<String, dynamic>> createProduct({
    required String shopId,
    required String nameAr,
    required String category,
    required List<Uint8List> imageBytesList,
    required List<String> imageNamesList,
    double? price,
    String? nameEn,
    String? descriptionAr,
    String? descriptionEn,
    String? audience,
    String? clothingType,
    List<String>? sizes,
    List<String>? colors,
    int? stockQuantity,
    String? perfumeVolume,
    double? discountPercent,
    String? discountStart,
    String? discountEnd,
    String? discountNote,
  }) async {
    try {
      final formData = FormData.fromMap({
        'shop_id': shopId,
        'name_ar': nameAr,
        'category': category,
        if (price != null) 'price': price,
        if (nameEn != null) 'name_en': nameEn,
        if (descriptionAr != null) 'description_ar': descriptionAr,
        if (descriptionEn != null) 'description_en': descriptionEn,
        if (audience != null) 'audience': audience,
        if (clothingType != null) 'clothing_type': clothingType,
        if (sizes != null) 'sizes': sizes.join(','),
        if (colors != null) 'colors': colors.join(','),
        if (stockQuantity != null) 'stock_quantity': stockQuantity,
        if (perfumeVolume != null) 'perfume_volume': perfumeVolume,
        if (discountPercent != null) 'discount_percent': discountPercent,
        if (discountStart != null) 'discount_start': discountStart,
        if (discountEnd != null) 'discount_end': discountEnd,
        if (discountNote != null) 'discount_note': discountNote,
      });

      // Add images
      for (var i = 0; i < imageBytesList.length; i++) {
        formData.files.add(MapEntry(
          'images',
          MultipartFile.fromBytes(
            imageBytesList[i],
            filename: imageNamesList.length > i
                ? imageNamesList[i]
                : 'product_$i.jpg',
          ),
        ));
      }

      final response = await _client.post(
        '/products/add',
        data: formData,
      );

      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ في إضافة المنتج',
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // UPDATE PRODUCT (Merchant)
  // ═══════════════════════════════════════════════════════════════════

  /// Update existing product
  Future<Map<String, dynamic>> updateProduct({
    required String productId,
    String? nameAr,
    String? nameEn,
    String? descriptionAr,
    String? descriptionEn,
    double? price,
    String? category,
    String? audience,
    String? clothingType,
    List<String>? sizes,
    List<String>? colors,
    int? stockQuantity,
    String? perfumeVolume,
    List<Uint8List>? newImageBytesList,
    List<String>? newImageNamesList,
    List<String>? imagesToDelete,
    double? discountPercent,
    String? discountStart,
    String? discountEnd,
    String? discountNote,
  }) async {
    try {
      final formData = FormData.fromMap({
        if (nameAr != null) 'name_ar': nameAr,
        if (nameEn != null) 'name_en': nameEn,
        if (descriptionAr != null) 'description_ar': descriptionAr,
        if (descriptionEn != null) 'description_en': descriptionEn,
        if (price != null) 'price': price,
        if (category != null) 'category': category,
        if (audience != null) 'audience': audience,
        if (clothingType != null) 'clothing_type': clothingType,
        if (sizes != null) 'sizes': sizes.join(','),
        if (colors != null) 'colors': colors.join(','),
        if (stockQuantity != null) 'stock_quantity': stockQuantity,
        if (perfumeVolume != null) 'perfume_volume': perfumeVolume,
        if (imagesToDelete != null)
          'images_to_delete': imagesToDelete.join(','),
        if (discountPercent != null) 'discount_percent': discountPercent,
        if (discountStart != null) 'discount_start': discountStart,
        if (discountEnd != null) 'discount_end': discountEnd,
        if (discountNote != null) 'discount_note': discountNote,
      });

      // Add new images if provided
      if (newImageBytesList != null) {
        for (var i = 0; i < newImageBytesList.length; i++) {
          formData.files.add(MapEntry(
            'new_images',
            MultipartFile.fromBytes(
              newImageBytesList[i],
              filename:
                  (newImageNamesList != null && newImageNamesList.length > i)
                      ? newImageNamesList[i]
                      : 'product_update_$i.jpg',
            ),
          ));
        }
      }

      final response = await _client.put(
        '/products/$productId',
        data: formData,
      );

      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ في تحديث المنتج',
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // DELETE PRODUCT (Merchant)
  // ═══════════════════════════════════════════════════════════════════

  /// Delete a product
  Future<bool> deleteProduct(String productId) async {
    try {
      final response = await _client.delete('/products/$productId');
      final data = response.data;
      return data['success'] == true;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ في حذف المنتج',
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // GET SIMILAR PRODUCTS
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

      final List<dynamic> data = response.data['products'] ?? response.data;
      return data.map((json) => Product.fromJson(json)).toList();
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
        '/api/products/complete-look/$productId',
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
}
