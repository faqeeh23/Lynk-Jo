import 'package:flutter/services.dart';

/// Utility class for haptic feedback throughout the app
class AppHaptics {
  /// Light feedback for button taps
  static void lightImpact() => HapticFeedback.lightImpact();

  /// Medium feedback for significant actions
  static void mediumImpact() => HapticFeedback.mediumImpact();

  /// Heavy feedback for important confirmations
  static void heavyImpact() => HapticFeedback.heavyImpact();

  /// Selection feedback for toggles/switches
  static void selectionClick() => HapticFeedback.selectionClick();

  /// Vibrate feedback for errors
  static void vibrate() => HapticFeedback.vibrate();
}
