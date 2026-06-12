// lib/core/widgets/responsive_constraints.dart
// Lightweight responsive layout utilities.
//
// Usage — wrap the scrollable body of any primary screen:
//   Scaffold(
//     body: ResponsiveBody(child: MyContent()),
//   )

import 'package:flutter/material.dart';

/// Breakpoints matching the 8-pt grid design system.
class Breakpoints {
  Breakpoints._();

  /// Max width for a single-column phone layout.
  static const double phone = 480;

  /// Anything wider uses a centered, constrained column.
  static const double tablet = 600;

  /// Max content width on wide displays (tablet / foldable / web).
  static const double maxContentWidth = 600;
}

/// Constrains [child] to [Breakpoints.maxContentWidth] and centres it on
/// wide screens (tablet, foldable, web). On narrow phones it takes the full
/// width unchanged.
///
/// Drop this directly inside `Scaffold.body` or as the top-level widget of
/// any `ListView` / `CustomScrollView` that should not stretch edge-to-edge
/// on tablets.
class ResponsiveBody extends StatelessWidget {
  const ResponsiveBody({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth <= Breakpoints.tablet) {
          return child;
        }
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: Breakpoints.maxContentWidth),
            child: child,
          ),
        );
      },
    );
  }
}

/// Evaluates which breakpoint the current [BuildContext] falls into.
class ResponsiveUtil {
  ResponsiveUtil._();

  static bool isPhone(BuildContext context) =>
      MediaQuery.sizeOf(context).width <= Breakpoints.phone;

  static bool isTablet(BuildContext context) =>
      MediaQuery.sizeOf(context).width > Breakpoints.phone;
}
