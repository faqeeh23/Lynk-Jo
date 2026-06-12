// lib/core/services/favorites_api.dart
// Favorites API Service

import 'package:dio/dio.dart';
import '../models/product_model.dart';
import '../exceptions/api_exception.dart';
import 'api_client.dart';

class FavoritesApi {
  final ApiClient _client;

  FavoritesApi(this._client);

  // ═══════════════════════════════════════════════════════════════════
  // GET FAVORITES
  // ═══════════════════════════════════════════════════════════════════

  /// Get user's favorite products
  Future<List<Product>> getFavorites() async {
    try {
      final response = await _client.get('/favorites');
      final data = response.data;

      // Backend returns {"success": true, "favorites": [...]}
      final List<dynamic> list = (data is Map && data['favorites'] is List)
          ? data['favorites'] as List
          : <dynamic>[];

      return list
          .map((json) => Product.fromJson(json as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ أثناء تحميل المفضلات',
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // ADD TO FAVORITES
  // ═══════════════════════════════════════════════════════════════════

  /// Add product to favorites
  Future<void> addToFavorites(String productId) async {
    try {
      await _client.post(
        '/favorites',
        data: {'product_id': productId},
      );
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ أثناء إضافة المنتج للمفضلة',
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // REMOVE FROM FAVORITES
  // ═══════════════════════════════════════════════════════════════════

  /// Remove product from favorites
  Future<void> removeFromFavorites(String productId) async {
    try {
      await _client.delete('/favorites/$productId');
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ أثناء إزالة المنتج من المفضلة',
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // CHECK IF FAVORITE
  // ═══════════════════════════════════════════════════════════════════

  /// Check if product is in favorites
  Future<bool> isFavorite(String productId) async {
    try {
      final response = await _client.get('/favorites/check/$productId');
      final data = response.data;
      if (data is Map) {
        return data['is_favorite'] == true || data['isFavorite'] == true;
      }
      return false;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      return false; // إذا فشل الطلب، نعتبر المنتج غير مفضل
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // TOGGLE FAVORITE
  // ═══════════════════════════════════════════════════════════════════

  /// Toggle product favorite status
  Future<bool> toggleFavorite(String productId) async {
    try {
      // Check current status first, then add or remove
      final currentStatus = await isFavorite(productId);
      if (currentStatus) {
        await removeFromFavorites(productId);
        return false;
      } else {
        await addToFavorites(productId);
        return true;
      }
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ أثناء تحديث المفضلة',
      );
    }
  }
}
