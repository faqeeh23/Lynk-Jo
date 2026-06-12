// lib/core/services/users_api.dart
// Users API Service - User profile and management

import 'package:dio/dio.dart';
import '../exceptions/api_exception.dart';
import 'api_client.dart';

class UsersApi {
  final ApiClient _client;

  UsersApi(this._client);

  // ═══════════════════════════════════════════════════════════════════
  // USER PROFILE
  // ═══════════════════════════════════════════════════════════════════

  /// Get user profile by ID
  Future<Map<String, dynamic>> getUserProfile(String userId) async {
    try {
      final response = await _client.get('/users/$userId');
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ أثناء تحميل بيانات المستخدم',
      );
    }
  }

  /// Update user profile
  Future<Map<String, dynamic>> updateUserProfile({
    required String userId,
    String? name,
    String? phone,
    String? password,
  }) async {
    try {
      final response = await _client.put(
        '/users/$userId',
        data: {
          if (name != null) 'name': name,
          if (phone != null) 'phone': phone,
          if (password != null) 'password': password,
        },
      );

      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ في تحديث البيانات',
      );
    }
  }

  /// Sync user from Firebase to backend
  Future<Map<String, dynamic>> syncUserFromFirebase({
    required String uid,
    required String email,
    String? name,
    String? displayName,
  }) async {
    try {
      final response = await _client.post(
        '/users/sync-firebase',
        data: {
          'uid': uid,
          'email': email,
          if (name != null) 'name': name,
          if (displayName != null) 'display_name': displayName,
        },
      );

      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ في مزامنة المستخدم',
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // FOLLOWING
  // ═══════════════════════════════════════════════════════════════════

  /// Get list of stores user is following
  Future<List<Map<String, dynamic>>> getUserFollowing(String userId) async {
    try {
      final response = await _client.get('/users/$userId/following');
      final data = response.data;

      if (data['success'] == true && data['following'] != null) {
        return List<Map<String, dynamic>>.from(data['following']);
      }
      return [];
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ أثناء تحميل المتابَعات',
      );
    }
  }

  /// Check if user follows a specific store
  Future<bool> checkFollowStatus({
    required String storeId,
    required String userId,
  }) async {
    try {
      final response = await _client.get(
        '/users/check-follow',
        queryParameters: {
          'store_id': storeId,
          'user_id': userId,
        },
      );

      final data = response.data;
      return data['is_following'] == true;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      return false;
    }
  }

  /// Get user's favorite products
  Future<List<Map<String, dynamic>>> getUserFavorites(String userId) async {
    try {
      final response = await _client.get('/users/$userId/favorites');
      final data = response.data;

      if (data['success'] == true && data['favorites'] != null) {
        return List<Map<String, dynamic>>.from(data['favorites']);
      }
      return [];
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ أثناء تحميل المفضلة',
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // BULK OPERATIONS
  // ═══════════════════════════════════════════════════════════════════

  /// Delete all user's products (admin/cleanup)
  Future<Map<String, dynamic>> deleteUserProducts(String userId) async {
    try {
      final response = await _client.delete('/users/$userId/products');
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ في حذف المنتجات',
      );
    }
  }

  /// Delete all user's favorites
  Future<Map<String, dynamic>> deleteUserFavorites(String userId) async {
    try {
      final response = await _client.delete('/users/$userId/favorites');
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ في حذف المفضلة',
      );
    }
  }
}
