// lib/shared/widgets/in_app_notification_overlay.dart
// Premium In-App Notification Toast Banner

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../core/theme/app_colors.dart';

/// Global key for showing in-app notification banners from anywhere
final inAppNotificationKey = GlobalKey<InAppNotificationOverlayState>();

/// Overlay widget that slides notification banners down from the top
class InAppNotificationOverlay extends StatefulWidget {
  final Widget child;

  const InAppNotificationOverlay({
    super.key,
    required this.child,
  });

  @override
  State<InAppNotificationOverlay> createState() =>
      InAppNotificationOverlayState();

  /// Show an in-app notification banner from anywhere in the app
  static void show({
    required String title,
    required String body,
    IconData? icon,
    Color? iconColor,
    VoidCallback? onTap,
    Duration duration = const Duration(seconds: 4),
  }) {
    inAppNotificationKey.currentState?.showNotification(
      title: title,
      body: body,
      icon: icon,
      iconColor: iconColor,
      onTap: onTap,
      duration: duration,
    );
  }
}

class InAppNotificationOverlayState extends State<InAppNotificationOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<Offset> _slideAnimation;
  Timer? _autoDismissTimer;

  bool _isVisible = false;
  String _title = '';
  String _body = '';
  IconData _icon = Icons.notifications;
  Color _iconColor = AppColors.primary500;
  VoidCallback? _onTap;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1.5),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    ));
  }

  @override
  void dispose() {
    _autoDismissTimer?.cancel();
    _animController.dispose();
    super.dispose();
  }

  void showNotification({
    required String title,
    required String body,
    IconData? icon,
    Color? iconColor,
    VoidCallback? onTap,
    Duration duration = const Duration(seconds: 4),
  }) {
    _autoDismissTimer?.cancel();

    setState(() {
      _title = title;
      _body = body;
      _icon = icon ?? _getIconForTitle(title);
      _iconColor = iconColor ?? _getColorForTitle(title);
      _onTap = onTap;
      _isVisible = true;
    });

    _animController.forward();

    _autoDismissTimer = Timer(duration, () {
      _dismiss();
    });
  }

  void _dismiss() {
    _animController.reverse().then((_) {
      if (mounted) {
        setState(() => _isVisible = false);
      }
    });
  }

  IconData _getIconForTitle(String title) {
    if (title.contains('طلب')) return Icons.shopping_bag_rounded;
    if (title.contains('رسالة')) return Icons.chat_bubble_rounded;
    if (title.contains('عرض')) return Icons.local_offer_rounded;
    if (title.contains('متابع')) return Icons.person_add_rounded;
    return Icons.notifications_rounded;
  }

  Color _getColorForTitle(String title) {
    if (title.contains('طلب')) return const Color(0xFF10B981);
    if (title.contains('رسالة')) return const Color(0xFF3B82F6);
    if (title.contains('عرض')) return const Color(0xFFF59E0B);
    if (title.contains('متابع')) return const Color(0xFF8B5CF6);
    return AppColors.primary500;
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_isVisible)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SlideTransition(
              position: _slideAnimation,
              child: GestureDetector(
                onTap: () {
                  _dismiss();
                  _onTap?.call();
                },
                onVerticalDragEnd: (details) {
                  if (details.primaryVelocity != null &&
                      details.primaryVelocity! < 0) {
                    _dismiss();
                  }
                },
                child: SafeArea(
                  child: Container(
                    margin:
                        EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                    padding: EdgeInsets.all(14.w),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16.r),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                        BoxShadow(
                          color: _iconColor.withValues(alpha: 0.15),
                          blurRadius: 15,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        // Icon
                        Container(
                          width: 44.w,
                          height: 44.w,
                          decoration: BoxDecoration(
                            color: _iconColor.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(_icon, color: _iconColor, size: 22),
                        ),
                        SizedBox(width: 12.w),
                        // Text
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _title,
                                style: GoogleFonts.cairo(
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF1E293B),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              SizedBox(height: 2.h),
                              Text(
                                _body,
                                style: GoogleFonts.cairo(
                                  fontSize: 12.sp,
                                  color: const Color(0xFF64748B),
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        // Close
                        GestureDetector(
                          onTap: _dismiss,
                          child: Padding(
                            padding: EdgeInsets.all(4.w),
                            child: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
