import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../models/store_model.dart';
import '../exceptions/api_exception.dart';
import 'api_client.dart';

class UserApi {
  final ApiClient _client;

  UserApi(this._client);

  // ═══════════════════════════════════════════════════════════════════
  // USER PROFILE
  // ═══════════════════════════════════════════════════════════════════

  /// Get user profile by ID
  Future<User?> getUserProfile(String userId) async {
    try {
      final response = await _client.get('/users/$userId');
      final data = response.data;

      if (data['success'] == true && data['user'] != null) {
        return User.fromJson(data['user']);
      }
      return null;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(message: e.toString());
    }
  }

  /// Sync user data from Firebase to Backend
  Future<bool> syncUser({
    required String uid,
    required String name,
    required String email,
    String role = 'user',
  }) async {
    try {
      final response = await _client.post('/users/add', data: {
        'id': uid,
        'name': name,
        'email': email,
        'role': role,
      });
      return response.data['success'] == true;
    } catch (e) {
      debugPrint('Sync user failed: $e');
      return false;
    }
  }

  /// Update user profile
  Future<bool> updateProfile(
    String userId, {
    String? name,
    String? phone,
    String? password,
  }) async {
    try {
      final updates = <String, dynamic>{};
      if (name != null) updates['name'] = name;
      if (phone != null) updates['phone'] = phone;
      if (password != null) updates['password'] = password;

      if (updates.isEmpty) return true;

      final response = await _client.put('/users/$userId', data: updates);
      return response.data['success'] == true;
    } catch (e) {
      throw ApiException(message: e.toString());
    }
  }

  /// Create new user (Manual registration)
  Future<String?> createUser({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.post('/auth/create-user', data: {
        'name': name,
        'email': email,
        'password': password,
        'role': 'user',
      });

      final data = response.data;
      if (data['success'] == true || data['ok'] == true) {
        return data['uid'];
      }
      throw ApiException(message: data['detail'] ?? 'Failed to create user');
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Permanently delete the user account from the backend.
  Future<void> deleteAccount(String userId) async {
    try {
      await _client.delete('/users/$userId/account');
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Logout (Backend invalidate)
  Future<void> logout() async {
    try {
      await _client.post('/auth/logout');
    } catch (_) {
      // Ignore
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // REFERRAL & POINTS
  // ═══════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> getReferralInfo() async {
    try {
      final response = await _client.get('/users/me/referral-code');
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<Map<String, dynamic>> applyReferralCode(String code) async {
    try {
      final response =
          await _client.post('/users/apply-referral', data: {'code': code});
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<Map<String, dynamic>> redeemPoints() async {
    try {
      final response = await _client.post('/users/me/redeem-points');
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // PASSWORD RESET (custom backend flow)
  // ═══════════════════════════════════════════════════════════════════

  Future<void> forgotPasswordSendCode(String email) async {
    try {
      await _client.post('/auth/forgot-password', data: {'email': email});
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> verifyResetCode(String email, String code) async {
    try {
      await _client
          .post('/auth/verify-code', data: {'email': email, 'code': code});
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> resetPasswordWithCode(
      String email, String code, String newPassword) async {
    try {
      await _client.post('/auth/reset-password', data: {
        'email': email,
        'code': code,
        'new_password': newPassword,
      });
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // EMAIL VERIFICATION
  // ═══════════════════════════════════════════════════════════════════

  Future<void> sendVerificationCode(String email) async {
    try {
      await _client
          .post('/auth/send-verification-code', data: {'email': email});
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> verifyEmailCode(String email, String code) async {
    try {
      await _client.post('/auth/verify-email-code',
          data: {'email': email, 'code': code});
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // FOLLOWING
  // ═══════════════════════════════════════════════════════════════════

  /// Get stores the user follows
  Future<List<Store>> getFollowingStores(String userId) async {
    try {
      final response = await _client.get('/users/$userId/following');
      final data = response.data;

      if (data['success'] == true && data['following'] != null) {
        return (data['following'] as List)
            .map((json) => Store.fromJson(json))
            .toList();
      }
      return [];
    } catch (e) {
      debugPrint('Get following failed: $e');
      return [];
    }
  }
}
