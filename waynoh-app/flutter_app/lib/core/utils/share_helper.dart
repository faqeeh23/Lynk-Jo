// lib/core/utils/share_helper.dart
// Deep Linking Share Utility for Products & Stores

import 'package:share_plus/share_plus.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../services/analytics_service.dart';

/// Share helper for generating deep links and sharing content
class ShareHelper {
  final AnalyticsService _analytics;

  ShareHelper(this._analytics);

  /// Share a product link
  /// Deep link: https://lynk.app/product/{id}
  Future<void> shareProduct({
    required String productId,
    required String productName,
    double? price,
  }) async {
    final link = 'https://lynk.app/product/$productId';
    final text = '🛍️ $productName\nتسوق الآن على لينك:\n$link';

    await SharePlus.instance.share(ShareParams(text: text));

    // Track share event
    _analytics.logShare(contentType: 'product', itemId: productId);
  }

  /// Share a store link
  /// Deep link: https://lynk.app/store/{id}
  Future<void> shareStore({
    required String storeId,
    required String storeName,
  }) async {
    final link = 'https://lynk.app/store/$storeId';
    final text = '🏪 $storeName\nتصفح المتجر على لينك:\n$link';

    await SharePlus.instance.share(ShareParams(text: text));

    // Track share event
    _analytics.logShare(contentType: 'store', itemId: storeId);
  }
}

/// Riverpod provider
final shareHelperProvider = Provider<ShareHelper>((ref) {
  return ShareHelper(ref.read(analyticsProvider));
});
