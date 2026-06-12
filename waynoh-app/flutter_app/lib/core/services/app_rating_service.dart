// lib/core/services/app_rating_service.dart
// App Rating Service — prompts user for review after first successful order

import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class AppRatingService {
  static const String _hasCompletedOrderKey = 'has_completed_order';
  static const String _hasRequestedReviewKey = 'has_requested_review';

  final InAppReview _inAppReview = InAppReview.instance;

  /// Call after a successful order to potentially trigger review prompt.
  /// Only prompts once, on the first successful order.
  Future<void> maybeRequestReview() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Already requested before — don't bother again
      if (prefs.getBool(_hasRequestedReviewKey) == true) {
        debugPrint('[RATING] Already requested review, skipping');
        return;
      }

      // Mark that user has completed an order
      await prefs.setBool(_hasCompletedOrderKey, true);

      // Check if the in-app review is available on this device
      final isAvailable = await _inAppReview.isAvailable();
      if (!isAvailable) {
        debugPrint('[RATING] In-app review not available on this device');
        return;
      }

      // Short delay so it doesn't compete with the order success dialog
      await Future.delayed(const Duration(seconds: 2));

      // Request the review
      await _inAppReview.requestReview();
      await prefs.setBool(_hasRequestedReviewKey, true);

      debugPrint('[RATING] ✅ Review requested successfully');
    } catch (e) {
      debugPrint('[RATING] ❌ Error requesting review: $e');
    }
  }

  /// Reset for testing purposes
  Future<void> resetReviewState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_hasCompletedOrderKey);
    await prefs.remove(_hasRequestedReviewKey);
  }
}

/// Riverpod provider
final appRatingServiceProvider = Provider<AppRatingService>((ref) {
  return AppRatingService();
});
