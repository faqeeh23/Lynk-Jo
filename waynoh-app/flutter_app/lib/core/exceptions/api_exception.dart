// lib/core/exceptions/api_exception.dart
// Custom Exception للتعامل مع API Errors

import 'package:dio/dio.dart';

/// Custom API Exception مع رسائل بالعربية
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final String arabicMessage;

  ApiException({
    required this.message,
    this.statusCode,
    String? arabicMessage,
  }) : arabicMessage = arabicMessage ?? _getArabicMessage(statusCode);

  /// تحويل DioException إلى ApiException
  factory ApiException.fromDioError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return ApiException(
          message: 'Connection timeout',
          statusCode: null,
          arabicMessage: 'انتهت مهلة الاتصال. يرجى المحاولة مرة أخرى',
        );

      case DioExceptionType.badResponse:
        final statusCode = error.response?.statusCode;
        // FastAPI returns {"detail": "..."}, fallback to 'message'
        final responseData = error.response?.data;
        final detail = (responseData is Map)
            ? (responseData['detail'] ?? responseData['message'])
            : null;
        final detailStr = detail?.toString();
        return ApiException(
          message: detailStr ?? error.message ?? 'Bad response',
          statusCode: statusCode,
          arabicMessage: _getArabicMessage(statusCode),
        );

      case DioExceptionType.cancel:
        return ApiException(
          message: 'Request cancelled',
          arabicMessage: 'تم إلغاء الطلب',
        );

      case DioExceptionType.connectionError:
        return ApiException(
          message: 'Connection error',
          arabicMessage: 'خطأ في الاتصال. تحقق من اتصالك بالإنترنت',
        );

      case DioExceptionType.badCertificate:
        return ApiException(
          message: 'Bad certificate',
          arabicMessage: 'خطأ في شهادة الأمان',
        );

      case DioExceptionType.unknown:
        return ApiException(
          message: error.message ?? 'Unknown error',
          arabicMessage: 'حدث خطأ غير متوقع',
        );
    }
  }

  /// الحصول على رسالة خطأ بالعربية حسب الـ status code
  static String _getArabicMessage(int? statusCode) {
    if (statusCode == null) return 'حدث خطأ غير متوقع';

    switch (statusCode) {
      case 400:
        return 'طلب غير صحيح';
      case 401:
        return 'يرجى تسجيل الدخول للمتابعة';
      case 403:
        return 'غير مصرح لك بهذا الإجراء';
      case 404:
        return 'لم يتم العثور على البيانات المطلوبة';
      case 409:
        return 'البيانات موجودة بالفعل';
      case 422:
        return 'البيانات المدخلة غير صحيحة';
      case 429:
        return 'تم تجاوز عدد الطلبات المسموح. يرجى المحاولة لاحقاً';
      case 500:
      case 502:
      case 503:
        return 'خطأ في الخادم. يرجى المحاولة لاحقاً';
      default:
        return 'حدث خطأ غير متوقع (رمز الخطأ: $statusCode)';
    }
  }

  @override
  String toString() {
    return 'ApiException: $message${statusCode != null ? ' (Status: $statusCode)' : ''}';
  }
}
