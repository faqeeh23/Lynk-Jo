// lib/core/services/banners_api.dart
// Banners API Service

import 'package:dio/dio.dart';
import '../models/banner_model.dart';
import '../exceptions/api_exception.dart';
import 'api_client.dart';
import 'dart:typed_data';

class BannersApi {
  final ApiClient _client;

  BannersApi(this._client);

  // ═══════════════════════════════════════════════════════════════════
  // GET BANNERS
  // ═══════════════════════════════════════════════════════════════════

  /// Get all active banners
  Future<List<AppBanner>> getBanners() async {
    try {
      final response = await _client.get('/api/banners');

      final List<dynamic> data = response.data['banners'] ?? response.data;
      return data.map((json) => AppBanner.fromJson(json)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ أثناء تحميل البنرات',
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // UPLOAD BANNER (ADMIN)
  // ═══════════════════════════════════════════════════════════════════

  /// Upload new banner image
  Future<AppBanner> uploadBanner(
    Uint8List imageBytes,
    String imageName, {
    String? linkUrl,
  }) async {
    try {
      // Create multipart file from image
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(
          imageBytes,
          filename: imageName,
        ),
        if (linkUrl != null) 'link_url': linkUrl,
      });

      final response = await _client.post(
        '/api/admin/banners',
        data: formData,
      );

      return AppBanner.fromJson(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ أثناء رفع البنر',
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // DELETE BANNER (ADMIN)
  // ═══════════════════════════════════════════════════════════════════

  /// Delete banner by ID
  Future<void> deleteBanner(String bannerId) async {
    try {
      await _client.delete('/api/admin/banners/$bannerId');
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ أثناء حذف البنر',
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // GET DASHBOARD STATS (ADMIN)
  // ═══════════════════════════════════════════════════════════════════

  /// Get admin dashboard statistics
  Future<Map<String, dynamic>> getDashboardStats() async {
    try {
      final response = await _client.get('/api/admin/dashboard-stats');
      return response.data;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ أثناء تحميل الإحصائيات',
      );
    }
  }
}
