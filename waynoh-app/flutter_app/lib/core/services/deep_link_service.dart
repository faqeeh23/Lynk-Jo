// lib/core/services/deep_link_service.dart
// Deep Link Service — handles incoming app links and navigates to the correct screen

import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class DeepLinkService {
  static final DeepLinkService _instance = DeepLinkService._internal();
  factory DeepLinkService() => _instance;
  DeepLinkService._internal();

  late final AppLinks _appLinks;
  GlobalKey<NavigatorState>? _navigatorKey;
  StreamSubscription<Uri>? _sub;
  bool _isInitialized = false;

  /// Set the navigator key so we can navigate from deep links
  void setNavigatorKey(GlobalKey<NavigatorState> key) {
    _navigatorKey = key;
  }

  /// Initialize deep link handling
  Future<void> init() async {
    if (_isInitialized) return;
    if (kIsWeb) {
      debugPrint('[DEEP LINK] Skipping on web');
      return;
    }

    _appLinks = AppLinks();

    // 1. Handle the initial link (cold start — app was not running)
    try {
      final initialUri = await _appLinks.getInitialLink();
      if (initialUri != null) {
        debugPrint('[DEEP LINK] Initial link: $initialUri');
        // Delay slightly to let the app finish initializing
        Future.delayed(const Duration(milliseconds: 1500), () {
          _handleUri(initialUri);
        });
      }
    } catch (e) {
      debugPrint('[DEEP LINK] Error getting initial link: $e');
    }

    // 2. Handle links while app is running (warm start)
    _sub = _appLinks.uriLinkStream.listen(
      (uri) {
        debugPrint('[DEEP LINK] Stream link: $uri');
        _handleUri(uri);
      },
      onError: (err) {
        debugPrint('[DEEP LINK] Stream error: $err');
      },
    );

    _isInitialized = true;
    debugPrint('[DEEP LINK] ✅ Initialized');
  }

  /// Parse the URI and navigate to the correct screen
  void _handleUri(Uri uri) {
    final context = _navigatorKey?.currentContext;
    if (context == null) {
      debugPrint('[DEEP LINK] No navigator context available');
      return;
    }

    // Extract the path — works for both:
    // https://lynk.app/product/abc123
    // lynk://app/product/abc123
    final pathSegments = uri.pathSegments;

    if (pathSegments.isEmpty) {
      debugPrint('[DEEP LINK] Empty path, going home');
      GoRouter.of(context).go('/');
      return;
    }

    final firstSegment = pathSegments[0];

    switch (firstSegment) {
      case 'product':
        if (pathSegments.length >= 2) {
          final productId = pathSegments[1];
          debugPrint('[DEEP LINK] → Navigating to product: $productId');
          GoRouter.of(context).push('/product/$productId');
        }
        break;

      case 'store':
        if (pathSegments.length >= 2) {
          final storeId = pathSegments[1];
          debugPrint('[DEEP LINK] → Navigating to store: $storeId');
          GoRouter.of(context).push('/store/$storeId');
        }
        break;

      case 'orders':
        if (pathSegments.length >= 2) {
          final orderId = pathSegments[1];
          debugPrint('[DEEP LINK] → Navigating to order: $orderId');
          GoRouter.of(context).push('/orders/$orderId');
        } else {
          GoRouter.of(context).push('/orders');
        }
        break;

      default:
        debugPrint('[DEEP LINK] Unknown path: ${uri.path}, going home');
        GoRouter.of(context).go('/');
    }
  }

  /// Clean up
  void dispose() {
    _sub?.cancel();
  }
}

/// Global singleton
final deepLinkService = DeepLinkService();
