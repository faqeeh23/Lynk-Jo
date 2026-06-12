// lib/core/network/network_exceptions.dart

import 'dart:async';
import 'dart:io';
import 'package:dio/dio.dart';

/// Centralized Exception parsing to handle TimeoutException, SocketException,
/// and standard HTTP errors gracefully. Returns user-friendly Arabic strings.
class NetworkExceptions {
  static String getErrorMessage(dynamic error) {
    if (error is Exception) {
      try {
        if (error is DioException) {
          switch (error.type) {
            case DioExceptionType.connectionTimeout:
            case DioExceptionType.sendTimeout:
            case DioExceptionType.receiveTimeout:
              return "انتهى وقت الاتصال. يرجى المحاولة مرة أخرى."; // Timeout!
            case DioExceptionType.badResponse:
              return _handleStatusCode(error.response?.statusCode);
            case DioExceptionType.cancel:
              return "تم إلغاء الطلب";
            case DioExceptionType.connectionError:
              return "لا يوجد اتصال بالإنترنت"; // No Internet
            default:
              if (error.error is SocketException) {
                return "تأكد من اتصالك بالإنترنت";
              } else if (error.error is TimeoutException) {
                return "نفذ الوقت المحدد للطلب.";
              }
              return "حدث خطأ في الاتصال بالخادم";
          }
        } else if (error is SocketException) {
          return "لا يوجد اتصال بالإنترنت";
        } else if (error is TimeoutException) {
          return "نفذ الوقت المحدد للطلب.";
        } else {
          return "حدث خطأ غير متوقع";
        }
      } on FormatException catch (_) {
        return "حدث خطأ في معالجة البيانات";
      } catch (_) {
        return "حدث خطأ غير متوقع";
      }
    } else {
      return "حدث خطأ غير متوقع";
    }
  }

  static String _handleStatusCode(int? statusCode) {
    switch (statusCode) {
      case 400: return "طلب غير صالح";
      case 401: return "غير مصرح لك بالوصول";
      case 403: return "ليس لديك صلاحية";
      case 404: return "البيانات غير موجودة";
      case 408: return "انتهى وقت الطلب";
      case 500: return "خطأ في الخادم الداخلي";
      case 503: return "الخدمة غير متوفرة حالياً";
      default:  return "حدث خطأ غير معروف ($statusCode)";
    }
  }
}
