// lib/core/widgets/tap_target.dart
// Enforces a minimum 48×48 logical-pixel touch target for any widget.
//
// Material & WCAG require at least 48×48 dp for interactive controls.
// Use this around small icon buttons, badges, or any widget whose visible
// size is smaller than 48 dp.
//
// Usage:
//   TapTarget(
//     onTap: () => ...,
//     child: HeroIcon(HeroIcons.heart, size: 22),
//   )

import 'package:flutter/material.dart';

/// Wraps [child] in a [GestureDetector] whose minimum hit area is
/// [minSize] × [minSize] logical pixels (default 48 × 48).
class TapTarget extends StatelessWidget {
  const TapTarget({
    super.key,
    required this.child,
    required this.onTap,
    this.minSize = 48.0,
    this.alignment = Alignment.center,
    this.borderRadius,
    this.splashColor,
    this.highlightColor,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double minSize;
  final AlignmentGeometry alignment;
  final BorderRadius? borderRadius;
  final Color? splashColor;
  final Color? highlightColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: borderRadius ?? BorderRadius.circular(minSize / 2),
        splashColor:
            splashColor ?? theme.colorScheme.primary.withValues(alpha: 0.12),
        highlightColor:
            highlightColor ?? theme.colorScheme.primary.withValues(alpha: 0.08),
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: minSize, minHeight: minSize),
          child: Align(alignment: alignment, child: child),
        ),
      ),
    );
  }
}
