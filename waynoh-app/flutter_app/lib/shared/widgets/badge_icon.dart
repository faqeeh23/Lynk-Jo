import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';

class BadgeIcon extends StatelessWidget {
  final Widget child;
  final int count;
  final Color? badgeColor;
  final Color? textColor;
  final bool showZero;

  const BadgeIcon({
    super.key,
    required this.child,
    required this.count,
    this.badgeColor,
    this.textColor,
    this.showZero = false,
  });

  @override
  Widget build(BuildContext context) {
    if (count == 0 && !showZero) {
      return child;
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          top: -4,
          left: -4,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: count > 9 ? 6 : 4,
              vertical: 2,
            ),
            decoration: BoxDecoration(
              color: badgeColor ?? AppColors.errorColor,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: Colors.white,
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: (badgeColor ?? AppColors.errorColor)
                      .withValues(alpha: 0.3),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            constraints: const BoxConstraints(
              minWidth: 18,
              minHeight: 18,
            ),
            child: Center(
              child: Text(
                count > 99 ? '99+' : count.toString(),
                style: GoogleFonts.cairo(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: textColor ?? Colors.white,
                  height: 1.2,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class BadgeContainer extends StatelessWidget {
  final Widget child;
  final String? label;
  final int? count;
  final Color? badgeColor;
  final Color? textColor;
  final bool showZero;
  final EdgeInsets? padding;

  const BadgeContainer({
    super.key,
    required this.child,
    this.label,
    this.count,
    this.badgeColor,
    this.textColor,
    this.showZero = false,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final shouldShow = (count != null && (count! > 0 || showZero)) ||
        (label != null && label!.isNotEmpty);

    if (!shouldShow) {
      return child;
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          top: -8,
          left: -8,
          child: Container(
            padding: padding ??
                EdgeInsets.symmetric(
                  horizontal: count != null ? 8 : 10,
                  vertical: count != null ? 4 : 6,
                ),
            decoration: BoxDecoration(
              color: badgeColor ?? AppColors.errorColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.white,
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: (badgeColor ?? AppColors.errorColor)
                      .withValues(alpha: 0.4),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              label ?? (count! > 99 ? '99+' : count.toString()),
              style: GoogleFonts.cairo(
                fontSize: count != null ? 11 : 10,
                fontWeight: FontWeight.bold,
                color: textColor ?? Colors.white,
                height: 1.1,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class PulsatingBadge extends StatefulWidget {
  final Widget child;
  final int count;
  final Color? badgeColor;

  const PulsatingBadge({
    super.key,
    required this.child,
    required this.count,
    this.badgeColor,
  });

  @override
  State<PulsatingBadge> createState() => _PulsatingBadgeState();
}

class _PulsatingBadgeState extends State<PulsatingBadge>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.count == 0) {
      return widget.child;
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        widget.child,
        Positioned(
          top: -4,
          left: -4,
          child: AnimatedBuilder(
            animation: _scaleAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: _scaleAnimation.value,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: widget.badgeColor ?? AppColors.errorColor,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: (widget.badgeColor ?? AppColors.errorColor)
                            .withValues(alpha: 0.5),
                        blurRadius: 8,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Positioned(
          top: -4,
          left: -4,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: widget.count > 9 ? 6 : 4,
              vertical: 2,
            ),
            decoration: BoxDecoration(
              color: widget.badgeColor ?? AppColors.errorColor,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: Colors.white,
                width: 1.5,
              ),
            ),
            constraints: const BoxConstraints(
              minWidth: 18,
              minHeight: 18,
            ),
            child: Center(
              child: Text(
                widget.count > 99 ? '99+' : widget.count.toString(),
                style: GoogleFonts.cairo(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  height: 1.2,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
