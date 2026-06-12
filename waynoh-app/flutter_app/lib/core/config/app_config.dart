// lib/core/config/app_config.dart
// Centralized app configuration with environment variable support

import 'package:flutter/foundation.dart';

class AppConfig {
  // ═══════════════════════════════════════════════════════════════════
  // API Configuration
  // ═══════════════════════════════════════════════════════════════════

  /// Backend API Base URL
  ///
  /// Can be configured via build arguments:
  /// ```
  /// flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080
  /// flutter build apk --dart-define=API_BASE_URL=https://waynoh-production.up.railway.app
  /// ```
  ///
  /// Development override options (pass via --dart-define):
  /// - `http://10.0.2.2:8080` - Android Emulator
  /// - `http://YOUR_IP:8080` - Physical device on same WiFi
  /// - `http://localhost:8080` - Web/Desktop
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.lynkjo.com', // Production Hetzner VPS
  );

  // ═══════════════════════════════════════════════════════════════════
  // Environment Detection
  // ═══════════════════════════════════════════════════════════════════

  /// Check if running in production mode
  static bool get isProduction =>
      apiBaseUrl.startsWith('https://') &&
      !apiBaseUrl.contains('localhost') &&
      !apiBaseUrl.contains('192.168') &&
      !apiBaseUrl.contains('10.0.2.2');

  /// Check if running in development mode
  static bool get isDevelopment => !isProduction;

  // ═══════════════════════════════════════════════════════════════════
  // API Timeouts
  // ═══════════════════════════════════════════════════════════════════

  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);
  static const Duration sendTimeout = Duration(seconds: 30);

  // ═══════════════════════════════════════════════════════════════════
  // Debug Info
  // ═══════════════════════════════════════════════════════════════════

  /// Print current configuration (useful for debugging)
  static void printConfig() {
    debugPrint('═══════════════════════════════════════════════════════════');
    debugPrint('App Configuration');
    debugPrint('═══════════════════════════════════════════════════════════');
    debugPrint('API Base URL: $apiBaseUrl');
    debugPrint('Environment: ${isProduction ? "PRODUCTION" : "DEVELOPMENT"}');
    debugPrint('═══════════════════════════════════════════════════════════');
  }
}
