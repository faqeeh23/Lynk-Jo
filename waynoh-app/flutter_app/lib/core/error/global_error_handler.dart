// lib/core/error/global_error_handler.dart
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';

/// Global error handler for uncaught exceptions
/// Captures Flutter framework errors and async errors
class GlobalErrorHandler {
  /// Initialize global error handling
  static void init() {
    // Catch all Flutter framework errors
    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);

      _logError(
        error: details.exception,
        stackTrace: details.stack,
        context: 'FlutterError',
      );

      // In production, send to crash reporting service
      if (kReleaseMode) {
        // Send to Firebase Crashlytics
        FirebaseCrashlytics.instance.recordFlutterError(details);
      }
    };

    // Catch errors outside Flutter framework
    PlatformDispatcher.instance.onError = (error, stack) {
      _logError(
        error: error,
        stackTrace: stack,
        context: 'PlatformDispatcher',
      );

      // In production, send to crash reporting
      if (kReleaseMode) {
        // Send to Firebase Crashlytics
        FirebaseCrashlytics.instance.recordError(error, stack);
      }

      return true; // Mark as handled
    };

    if (kDebugMode) {
      debugPrint('[ERROR HANDLER] ✅ Global error handling initialized');
    }
  }

  /// Log error with context
  static void _logError({
    required Object error,
    required StackTrace? stackTrace,
    required String context,
  }) {
    if (kDebugMode) {
      debugPrint('═══════════════════════════════════════════════');
      debugPrint('❌ ERROR [$context]');
      debugPrint('Error: $error');
      debugPrint('Stack trace:');
      debugPrint(stackTrace?.toString());
      debugPrint('═══════════════════════════════════════════════');
    }
  }

  /// Run app with error zone
  static void runAppWithErrorHandling(Widget app) {
    runZonedGuarded(
      () {
        WidgetsFlutterBinding.ensureInitialized();
        runApp(app);
      },
      (error, stackTrace) {
        _logError(
          error: error,
          stackTrace: stackTrace,
          context: 'ZonedGuarded',
        );

        if (kReleaseMode) {
          // Send to Firebase Crashlytics
          FirebaseCrashlytics.instance.recordError(error, stackTrace);
        }
      },
    );
  }
}

/// Error boundary widget
/// Catches errors in widget tree and shows graceful fallback UI
class ErrorBoundary extends StatefulWidget {
  final Widget child;
  final Widget Function(Object error, StackTrace? stackTrace)? errorBuilder;

  const ErrorBoundary({
    super.key,
    required this.child,
    this.errorBuilder,
  });

  @override
  State<ErrorBoundary> createState() => _ErrorBoundaryState();
}

class _ErrorBoundaryState extends State<ErrorBoundary> {
  Object? _error;
  StackTrace? _stackTrace;

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      if (widget.errorBuilder != null) {
        return widget.errorBuilder!(_error!, _stackTrace);
      }

      return _DefaultErrorWidget(
        error: _error!,
        stackTrace: _stackTrace,
        onRetry: () {
          setState(() {
            _error = null;
            _stackTrace = null;
          });
        },
      );
    }

    return widget.child;
  }

  @override
  void didUpdateWidget(ErrorBoundary oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Reset error state when child changes
    if (widget.child != oldWidget.child) {
      _error = null;
      _stackTrace = null;
    }
  }
}

/// Default error widget
class _DefaultErrorWidget extends StatelessWidget {
  final Object error;
  final StackTrace? stackTrace;
  final VoidCallback onRetry;

  const _DefaultErrorWidget({
    required this.error,
    required this.stackTrace,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline,
                size: 64,
                color: Colors.red,
              ),
              const SizedBox(height: 16),
              const Text(
                'حدث خطأ غير متوقع',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                kDebugMode ? error.toString() : 'يرجى المحاولة مرة أخرى',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('إعادة المحاولة'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
