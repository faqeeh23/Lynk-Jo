// lib/core/data/data_sources/remote/favorites_remote_data_source.dart

import 'package:dio/dio.dart';
import '../../../exceptions/api_exception.dart';
import '../../../models/product_model.dart';
import '../../../services/api_client.dart';

abstract interface class FavoritesRemoteDataSource {
  Future<List<Product>> getFavorites();
  Future<void> addToFavorites(String productId);
  Future<void> removeFromFavorites(String productId);
  Future<bool> isFavorite(String productId);
  Future<bool> toggleFavorite(String productId);
}

class FavoritesRemoteDataSourceImpl implements FavoritesRemoteDataSource {
  const FavoritesRemoteDataSourceImpl(this._client);
  final ApiClient _client;

  @override
  Future<List<Product>> getFavorites() async {
    try {
      final res = await _client.get('/favorites');
      final data = res.data;
      final list = (data is Map && data['favorites'] is List)
          ? data['favorites'] as List
          : <dynamic>[];
      return list
          .map((j) => Product.fromJson(j as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      // Endpoint may be absent on gateway — silent empty list for UI.
      if (e.response?.statusCode == 404) return [];
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<void> addToFavorites(String productId) async {
    try {
      await _client.post('/favorites', data: {'product_id': productId});
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<void> removeFromFavorites(String productId) async {
    try {
      await _client.delete('/favorites/$productId');
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  @override
  Future<bool> isFavorite(String productId) async {
    try {
      final res = await _client.get('/favorites/check/$productId');
      final data = res.data;
      if (data is Map) {
        return data['is_favorite'] == true || data['isFavorite'] == true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> toggleFavorite(String productId) async {
    final current = await isFavorite(productId);
    if (current) {
      await removeFromFavorites(productId);
      return false;
    } else {
      await addToFavorites(productId);
      return true;
    }
  }
}
