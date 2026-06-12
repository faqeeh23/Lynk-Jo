// lib/core/services/support_api.dart
// Support API Service - Report submission

import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../exceptions/api_exception.dart';
import '../models/support_models.dart';
import 'api_client.dart';

class SupportApi {
  final ApiClient _client;
  static const String _faqCacheKey = 'cached_faqs';
  static const String _infoCacheKey = 'cached_app_info';

  SupportApi(this._client);

  // ═══════════════════════════════════════════════════════════════════
  // DYNAMIC CONTENT
  // ═══════════════════════════════════════════════════════════════════

  /// Fetch all FAQs
  /// Maps to backend: GET /support/faq
  Future<List<SupportFaq>> getFaqs() async {
    try {
      final response = await _client.get('/support/faq');
      final dataList = response.data['faqs'] as List<dynamic>;
      
      // Cache data locally
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_faqCacheKey, jsonEncode(dataList));
      
      return dataList.map((e) => SupportFaq.fromJson(e)).toList();
    } on DioException catch (e) {
      // Try to load from cache if network fails
      final cached = await _getCachedData(_faqCacheKey);
      if (cached != null) {
        return (cached as List<dynamic>).map((e) => SupportFaq.fromJson(e)).toList();
      }
      
      throw ApiException.fromDioError(e);
    } catch (e) {
      final cached = await _getCachedData(_faqCacheKey);
      if (cached != null) {
        return (cached as List<dynamic>).map((e) => SupportFaq.fromJson(e)).toList();
      }
      
      throw ApiException(message: e.toString(), arabicMessage: 'حدث خطأ في تحميل الأسئلة الشائعة');
    }
  }

  /// Fetch App Info
  /// Maps to backend: GET /support/info
  Future<AppInfo> getAppInfo() async {
    try {
      final response = await _client.get('/support/info');
      final dataMap = response.data['info'] as Map<String, dynamic>;
      
      // Cache data locally
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_infoCacheKey, jsonEncode(dataMap));
      
      return AppInfo.fromJson(dataMap);
    } on DioException catch (e) {
      final cached = await _getCachedData(_infoCacheKey);
      if (cached != null) {
        return AppInfo.fromJson(cached);
      }
      
      throw ApiException.fromDioError(e);
    } catch (e) {
      final cached = await _getCachedData(_infoCacheKey);
      if (cached != null) {
        return AppInfo.fromJson(cached);
      }
      
      throw ApiException(message: e.toString(), arabicMessage: 'حدث خطأ في تحميل بيانات التطبيق');
    }
  }

  Future<dynamic> _getCachedData(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = prefs.getString(key);
      if (data != null) {
        return jsonDecode(data);
      }
    } catch (_) {}
    return null;
  }

  // ═══════════════════════════════════════════════════════════════════
  // SUBMIT REPORT
  // ═══════════════════════════════════════════════════════════════════

  /// Submit a support report (bug, account issue, suggestion, other)
  ///
  /// Maps to backend: POST /support/report
  Future<Map<String, dynamic>> createReport({
    required String type,
    required String description,
    String? userId,
    String? contactInfo,
    String? url,
    String? userAgent,
  }) async {
    try {
      final response = await _client.post(
        '/support/report',
        data: {
          'type': type,
          'description': description,
          if (userId != null) 'user_id': userId,
          if (contactInfo != null) 'contact_info': contactInfo,
          if (url != null) 'url': url,
          if (userAgent != null) 'user_agent': userAgent,
        },
      );

      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ في إرسال البلاغ',
      );
    }
  }
}
