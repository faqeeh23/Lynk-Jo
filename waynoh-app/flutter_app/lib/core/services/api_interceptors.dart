// lib/core/services/api_interceptors.dart
// Dio Interceptors للـ Authentication و Logging و Error Handling
//
// AuthInterceptor now accepts a [TokenProvider] instead of a Riverpod [Ref],
// making it fully decoupled from the state management framework.

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../network/token_provider.dart';
import '../exceptions/api_exception.dart';

// ═══════════════════════════════════════════════════════════════════════
// AUTH INTERCEPTOR - إضافة Firebase Auth Token (framework-free)
// ═══════════════════════════════════════════════════════════════════════

class AuthInterceptor extends Interceptor {
  final TokenProvider _tokens;

  AuthInterceptor(this._tokens);

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // Read the in-memory token via the injected getter (no I/O in the happy path).
    final token = await _tokens.getToken();

    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }

    return handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    // On 401: force-refresh the token once and retry the original request.
    if (err.response?.statusCode == 401 &&
        err.requestOptions.extra['token_refreshed'] != true) {
      debugPrint('🔄 401 Error - Refreshing token and retrying...');

      try {
        final newToken = await _tokens.refreshToken();

        if (newToken != null) {
          err.requestOptions.extra['token_refreshed'] = true;
          err.requestOptions.headers['Authorization'] = 'Bearer $newToken';

          try {
            final retryDio = Dio(BaseOptions(
              baseUrl: err.requestOptions.baseUrl,
              connectTimeout: err.requestOptions.connectTimeout,
              receiveTimeout: err.requestOptions.receiveTimeout,
              sendTimeout: err.requestOptions.sendTimeout,
            ));
            final response = await retryDio.fetch(err.requestOptions);
            return handler.resolve(response);
          } catch (e) {
            debugPrint('❌ Retry failed after token refresh: $e');
          }
        }
      } catch (e) {
        debugPrint('❌ Token refresh failed: $e');
      }
    }

    return super.onError(err, handler);
  }
}

// ═══════════════════════════════════════════════════════════════════════
// LOGGING INTERCEPTOR - تسجيل الطلبات والردود
// ═══════════════════════════════════════════════════════════════════════

/// GET paths that may legitimately return 404 until the backend ships them;
/// the app treats 404 as empty data — avoid scary ❌ logs for these.
bool _isOptionalFeature404Path(String path) {
  const optional = <String>[
    '/announcements',
    '/campaigns',
    '/favorites',
  ];
  for (final p in optional) {
    if (path == p || path.startsWith('$p?')) return true;
    if (path.startsWith('$p/')) return true;
  }
  return false;
}

class LoggingInterceptor extends Interceptor {
  /// Keys that may carry credentials and must never hit the console.
  static const _sensitiveHeaderKeys = {
    'authorization',
    'cookie',
    'set-cookie',
    'x-api-key',
    'x-auth-token',
  };

  /// Never print more than this many chars of a body.
  static const int _maxBodyChars = 1000;

  Map<String, dynamic> _redactHeaders(Map<String, dynamic> headers) {
    final redacted = <String, dynamic>{};
    headers.forEach((key, value) {
      if (_sensitiveHeaderKeys.contains(key.toLowerCase())) {
        redacted[key] = '***';
      } else {
        redacted[key] = value;
      }
    });
    return redacted;
  }

  String _truncate(Object? data) {
    if (data == null) return 'null';
    final s = data.toString();
    if (s.length <= _maxBodyChars) return s;
    return '${s.substring(0, _maxBodyChars)}… (${s.length - _maxBodyChars} more chars)';
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    debugPrint('🌐 REQUEST[${options.method}] => PATH: ${options.path}');
    debugPrint('📤 HEADERS: ${_redactHeaders(options.headers)}');
    if (options.data != null) {
      debugPrint('📦 BODY: ${_truncate(options.data)}');
    }
    return super.onRequest(options, handler);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    debugPrint(
        '✅ RESPONSE[${response.statusCode}] => PATH: ${response.requestOptions.path}');
    debugPrint('📥 DATA: ${_truncate(response.data)}');
    return super.onResponse(response, handler);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final path = err.requestOptions.path;
    final code = err.response?.statusCode;
    if (code == 404 && _isOptionalFeature404Path(path)) {
      if (kDebugMode) {
        debugPrint(
            'ℹ️ OPTIONAL[404] => PATH: $path (handled as empty; no user-facing error)');
      }
    } else {
      debugPrint(
          '❌ ERROR[${err.response?.statusCode}] => PATH: ${err.requestOptions.path}');
      debugPrint('💥 MESSAGE: ${err.message}');
      if (err.response?.data != null) {
        debugPrint('📛 ERROR DATA: ${_truncate(err.response?.data)}');
      }
    }
    return super.onError(err, handler);
  }
}

// ═══════════════════════════════════════════════════════════════════════
// ERROR INTERCEPTOR - معالجة الأخطاء
// ═══════════════════════════════════════════════════════════════════════

class ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    // تحويل DioException إلى ApiException
    final apiException = ApiException.fromDioError(err);

    // يمكن إضافة معالجة خاصة هنا (مثل Retry Logic)
    // مثلاً: إعادة المحاولة تلقائياً للأخطاء المؤقتة

    // تمرير الخطأ للمستوى التالي
    return handler.reject(
      DioException(
        requestOptions: err.requestOptions,
        error: apiException,
        response: err.response,
        type: err.type,
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// RETRY INTERCEPTOR - إعادة المحاولة تلقائياً (Optional)
// ═══════════════════════════════════════════════════════════════════════

class RetryInterceptor extends Interceptor {
  final int maxRetries;
  final Duration retryDelay;

  RetryInterceptor({
    this.maxRetries = 3,
    this.retryDelay = const Duration(seconds: 1),
  });

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    // إعادة المحاولة فقط للأخطاء المؤقتة
    if (_shouldRetry(err)) {
      final retryCount = err.requestOptions.extra['retryCount'] ?? 0;

      if (retryCount < maxRetries) {
        debugPrint('🔄 Retrying request (${retryCount + 1}/$maxRetries)...');

        // الانتظار قبل إعادة المحاولة
        await Future.delayed(retryDelay);

        // تحديث عدد المحاولات
        err.requestOptions.extra['retryCount'] = retryCount + 1;

        try {
          // Retry request using a properly configured Dio
          final retryDio = Dio(BaseOptions(
            baseUrl: err.requestOptions.baseUrl,
            connectTimeout: err.requestOptions.connectTimeout,
            receiveTimeout: err.requestOptions.receiveTimeout,
            sendTimeout: err.requestOptions.sendTimeout,
          ));
          final response = await retryDio.fetch(err.requestOptions);
          return handler.resolve(response);
        } catch (e) {
          return super.onError(err, handler);
        }
      }
    }

    return super.onError(err, handler);
  }

  bool _shouldRetry(DioException err) {
    // إعادة المحاولة للـ timeout و connection errors فقط
    return err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.sendTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.connectionError ||
        (err.response?.statusCode != null && err.response!.statusCode! >= 500);
  }
}
