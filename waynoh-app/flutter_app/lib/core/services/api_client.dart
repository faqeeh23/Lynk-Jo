// lib/core/services/api_client.dart
// Dio API Client المركزي
//
// ApiClient is a PURE DART class — it has zero Riverpod/Flutter dependencies.
// The Riverpod provider at the bottom of this file is the only place that
// bridges the DI framework and the network layer.

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'api_interceptors.dart';
import 'cache_interceptor.dart';
import '../config/app_config.dart';
import '../network/token_provider.dart';
import '../providers/token_cache_provider.dart';

// ═══════════════════════════════════════════════════════════════════════
// API CLIENT  (framework-free, fully unit-testable)
// ═══════════════════════════════════════════════════════════════════════

class ApiClient {
  static String get baseUrl => AppConfig.apiBaseUrl;

  late final Dio dio;

  /// [tokenProvider] supplies getToken / refreshToken callbacks so that
  /// [ApiClient] never needs to hold a Riverpod [Ref].
  ApiClient({required TokenProvider tokenProvider, bool enableRetry = false}) {
    dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        // Validate status - اعتبار 200-299 ناجحة فقط
        validateStatus: (status) {
          return status != null && status >= 200 && status < 300;
        },
      ),
    );

    // ═══════════════════════════════════════════════════════════════════
    // ADD INTERCEPTORS
    // ═══════════════════════════════════════════════════════════════════

    // 1. Cache Interceptor (first - to check cache before auth)
    dio.interceptors.add(CacheInterceptor());

    // 2. Auth Interceptor — receives TokenProvider, no Riverpod Ref
    dio.interceptors.add(AuthInterceptor(tokenProvider));

    // 3. Logging Interceptor (Development only — auto-disabled in release builds)
    if (kDebugMode) {
      dio.interceptors.add(LoggingInterceptor());
    }

    // 4. Retry Interceptor (Optional)
    if (enableRetry) {
      dio.interceptors.add(RetryInterceptor(
        maxRetries: 3,
        retryDelay: const Duration(seconds: 1),
      ));
    }

    // 5. Error Interceptor (must be last)
    dio.interceptors.add(ErrorInterceptor());
  }

  // ═══════════════════════════════════════════════════════════════════
  // HELPER METHODS
  // ═══════════════════════════════════════════════════════════════════

  /// GET request
  Future<Response> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return await dio.get(
      path,
      queryParameters: queryParameters,
      options: options,
    );
  }

  /// POST request
  Future<Response> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return await dio.post(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
    );
  }

  /// PUT request
  Future<Response> put(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return await dio.put(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
    );
  }

  /// PATCH request
  Future<Response> patch(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return await dio.patch(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
    );
  }

  /// DELETE request
  Future<Response> delete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return await dio.delete(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
    );
  }

  /// Upload file (web-compatible: uses bytes instead of file path)
  Future<Response> uploadFile(
    String path,
    Uint8List fileBytes,
    String fileName, {
    String fileKey = 'file',
    Map<String, dynamic>? data,
    ProgressCallback? onSendProgress,
  }) async {
    final formData = FormData.fromMap({
      fileKey: MultipartFile.fromBytes(fileBytes, filename: fileName),
      if (data != null) ...data,
    });

    return await dio.post(
      path,
      data: formData,
      onSendProgress: onSendProgress,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// RIVERPOD PROVIDER
// ═══════════════════════════════════════════════════════════════════════

/// Canonical provider for the shared [ApiClient] (Dio + full interceptor stack).
///
/// The [TokenProvider] facade is assembled here — this is the ONLY place
/// where the Riverpod world touches the network stack.  Everything below
/// this provider definition is framework-free.
final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    tokenProvider: TokenProvider(
      // Read the cached token synchronously from Riverpod state.
      getToken: () async => ref.read(tokenCacheProvider),
      // Force-refresh and return the new token (called on 401 errors).
      refreshToken: () => ref.read(tokenCacheProvider.notifier).refreshToken(),
    ),
    enableRetry: true,
  );
});
