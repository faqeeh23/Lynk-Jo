// lib/core/services/analytics_service.dart
// Centralized Firebase Analytics Service

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

// ═══════════════════════════════════════════════════════════════════════
// ANALYTICS SERVICE
// ═══════════════════════════════════════════════════════════════════════

class AnalyticsService {
  final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;

  /// Get observer for GoRouter/Navigator
  FirebaseAnalyticsObserver get observer =>
      FirebaseAnalyticsObserver(analytics: _analytics);

  // ─────────────────────────────────────────────────────────────────
  // E-COMMERCE EVENTS
  // ─────────────────────────────────────────────────────────────────

  /// Log when user views a product
  Future<void> logProductView({
    required String productId,
    required String productName,
    String? storeId,
    double? price,
  }) async {
    await _analytics.logViewItem(
      items: [
        AnalyticsEventItem(
          itemId: productId,
          itemName: productName,
          price: price,
          affiliation: storeId,
        ),
      ],
    );
  }

  /// Log when user adds item to cart
  Future<void> logAddToCart({
    required String productId,
    required String productName,
    required double price,
    int quantity = 1,
    String? storeId,
  }) async {
    await _analytics.logAddToCart(
      items: [
        AnalyticsEventItem(
          itemId: productId,
          itemName: productName,
          price: price,
          quantity: quantity,
          affiliation: storeId,
        ),
      ],
      value: price * quantity,
      currency: 'JOD',
    );
  }

  /// Log when user completes a purchase
  Future<void> logPurchase({
    required String orderId,
    required double total,
    required int itemCount,
  }) async {
    await _analytics.logPurchase(
      transactionId: orderId,
      value: total,
      currency: 'JOD',
      items: [
        AnalyticsEventItem(
          itemId: orderId,
          itemName: 'Order #$orderId',
          quantity: itemCount,
          price: total,
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // AI & DISCOVERY EVENTS
  // ─────────────────────────────────────────────────────────────────

  /// Log when user uses visual (AI) search
  Future<void> logVisualSearch({int? resultsCount}) async {
    await _analytics.logEvent(
      name: 'visual_search',
      parameters: {
        if (resultsCount != null) 'results_count': resultsCount,
      },
    );
  }

  /// Log text-based search
  Future<void> logSearch({required String query}) async {
    await _analytics.logSearch(searchTerm: query);
  }

  // ─────────────────────────────────────────────────────────────────
  // SOCIAL EVENTS
  // ─────────────────────────────────────────────────────────────────

  /// Log when user shares a product or store
  Future<void> logShare({
    required String contentType, // 'product' or 'store'
    required String itemId,
  }) async {
    await _analytics.logShare(
      contentType: contentType,
      itemId: itemId,
      method: 'app_share',
    );
  }

  /// Log when user submits a review
  Future<void> logReview({
    required String productId,
    required int rating,
  }) async {
    await _analytics.logEvent(
      name: 'submit_review',
      parameters: {
        'product_id': productId,
        'rating': rating,
      },
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // NAVIGATION
  // ─────────────────────────────────────────────────────────────────

  /// Log screen view
  Future<void> logScreenView(String screenName) async {
    await _analytics.logScreenView(screenName: screenName);
  }

  // ─────────────────────────────────────────────────────────────────
  // MERCHANT ONBOARDING
  // ─────────────────────────────────────────────────────────────────

  /// Funnel: signed-in merchant, GET /stores/owner → 404 (no store document).
  Future<void> logMerchantNoStoreViewed() async {
    await _analytics.logEvent(
      name: 'merchant_no_store_viewed',
    );
  }

  /// User tapped the primary CTA from the empty state (e.g. start registration).
  Future<void> logMerchantCreateStoreCtaTapped() async {
    await _analytics.logEvent(
      name: 'merchant_create_store_cta_tapped',
    );
  }

  /// User opened the create-store (registration) screen.
  Future<void> logMerchantCreateStoreScreenViewed() async {
    await _analytics.logEvent(
      name: 'merchant_create_store_screen_viewed',
    );
  }

  /// Registration submit succeeded (POST /stores 200 + success).
  Future<void> logMerchantCreateStoreSuccess() async {
    await _analytics.logEvent(
      name: 'merchant_create_store_success',
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// RIVERPOD PROVIDER
// ═══════════════════════════════════════════════════════════════════════

final analyticsProvider = Provider<AnalyticsService>((ref) {
  return AnalyticsService();
});
