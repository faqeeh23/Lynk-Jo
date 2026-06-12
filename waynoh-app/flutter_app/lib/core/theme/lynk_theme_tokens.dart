// lib/core/theme/lynk_theme_tokens.dart
// Product-specific design tokens exposed as a Material ThemeExtension.
//
// Usage:
//   final tokens = Theme.of(context).extension<LynkTokens>()!;
//   Container(color: tokens.badgeUrgent, ...)

import 'package:flutter/material.dart';
import 'app_colors.dart';

@immutable
class LynkTokens extends ThemeExtension<LynkTokens> {
  /// Heart icon on product cards.
  final Color like;

  /// Notification / cart count badge on a colored background.
  final Color badgeUrgent;

  /// Text on [badgeUrgent].
  final Color badgeUrgentForeground;

  /// Shimmer base and highlight colours for skeleton loaders.
  final Color shimmerBase;
  final Color shimmerHighlight;

  /// Scaffold / screen background (used by pages that want pure white vs the
  /// standard [ColorScheme.surface] / scaffoldBackgroundColor which is F8FAFC).
  final Color pageBackground;

  const LynkTokens({
    required this.like,
    required this.badgeUrgent,
    required this.badgeUrgentForeground,
    required this.shimmerBase,
    required this.shimmerHighlight,
    required this.pageBackground,
  });

  static const light = LynkTokens(
    like: AppColors.likeColor,
    badgeUrgent: Color(0xFFE8453C),
    badgeUrgentForeground: AppColors.textOnPrimary,
    shimmerBase: Color(0xFFE0E0E0),
    shimmerHighlight: Color(0xFFF5F5F5),
    pageBackground: AppColors.backgroundLight,
  );

  static const dark = LynkTokens(
    like: Color(0xFFFF6B8A),
    badgeUrgent: Color(0xFFFF5252),
    badgeUrgentForeground: Colors.white,
    shimmerBase: Color(0xFF2A2A2A),
    shimmerHighlight: Color(0xFF3A3A3A),
    pageBackground: Color(0xFF121212),
  );

  @override
  LynkTokens copyWith({
    Color? like,
    Color? badgeUrgent,
    Color? badgeUrgentForeground,
    Color? shimmerBase,
    Color? shimmerHighlight,
    Color? pageBackground,
  }) {
    return LynkTokens(
      like: like ?? this.like,
      badgeUrgent: badgeUrgent ?? this.badgeUrgent,
      badgeUrgentForeground:
          badgeUrgentForeground ?? this.badgeUrgentForeground,
      shimmerBase: shimmerBase ?? this.shimmerBase,
      shimmerHighlight: shimmerHighlight ?? this.shimmerHighlight,
      pageBackground: pageBackground ?? this.pageBackground,
    );
  }

  @override
  LynkTokens lerp(ThemeExtension<LynkTokens>? other, double t) {
    if (other is! LynkTokens) return this;
    return LynkTokens(
      like: Color.lerp(like, other.like, t)!,
      badgeUrgent: Color.lerp(badgeUrgent, other.badgeUrgent, t)!,
      badgeUrgentForeground:
          Color.lerp(badgeUrgentForeground, other.badgeUrgentForeground, t)!,
      shimmerBase: Color.lerp(shimmerBase, other.shimmerBase, t)!,
      shimmerHighlight:
          Color.lerp(shimmerHighlight, other.shimmerHighlight, t)!,
      pageBackground: Color.lerp(pageBackground, other.pageBackground, t)!,
    );
  }
}
