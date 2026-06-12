import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/widgets/login_prompt.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class NotificationsScreen extends HookConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final filter = useState<String>('all');

    if (!authState.isAuthenticated) {
      return const LoginPrompt(
        title: "الإشعارات",
        message: "قم بتسجيل الدخول لعرض إشعاراتك",
        icon: HeroIcons.bell,
      );
    }

    final userId = authState.user?['uid'] ?? authState.user?['id'] ?? '';
    final userPosition = authState.user?['position']?.toString() ?? 'buyer';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Column(
        children: [
          // Premium Gradient Header
          Container(
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 16,
              bottom: 16.h,
              left: 16.w,
              right: 16.w,
            ),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.primary600,
                  AppColors.primary500,
                  Color(0xFF9333EA),
                ],
              ),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(24),
                bottomRight: Radius.circular(24),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary500.withValues(alpha: 0.3),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: IconButton(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_forward,
                        color: Colors.white, size: 20),
                  ),
                ),
                Text(
                  "الإشعارات",
                  style: GoogleFonts.cairo(
                    fontSize: 20.sp,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                // Mark all as read button
                GestureDetector(
                  onTap: () async {
                    final batch = FirebaseFirestore.instance.batch();
                    final unread = await FirebaseFirestore.instance
                        .collection('notifications')
                        .where('userId', isEqualTo: userId)
                        .where('isRead', isEqualTo: false)
                        .get();
                    for (final doc in unread.docs) {
                      batch.update(doc.reference, {'isRead': true});
                    }
                    await batch.commit();
                  },
                  child: Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: const HeroIcon(HeroIcons.checkCircle,
                        color: Colors.white, size: 20),
                  ),
                ),
              ],
            ),
          ),

          // Tabs
          Container(
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 15.h),
            color: Colors.white,
            child: Row(
              children: [
                _FilterTab(
                  label: "غير المقروءة",
                  active: filter.value == 'unread',
                  onTap: () => filter.value = 'unread',
                ),
                SizedBox(width: 10.w),
                _FilterTab(
                  label: "الكل",
                  active: filter.value == 'all',
                  onTap: () => filter.value = 'all',
                ),
              ],
            ),
          ),

          // Merged notifications: personal + global broadcasts
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _buildPersonalQuery(userId, filter.value),
              builder: (context, personalSnap) {
                return StreamBuilder<QuerySnapshot>(
                  stream: _buildGlobalQuery(userPosition),
                  builder: (context, globalSnap) {
                    if (personalSnap.connectionState ==
                            ConnectionState.waiting &&
                        globalSnap.connectionState == ConnectionState.waiting) {
                      return const Center(
                          child: CircularProgressIndicator(
                              color: AppColors.primary500));
                    }

                    if (personalSnap.hasError && globalSnap.hasError) {
                      return Center(
                        child: Text("خطأ في تحميل الإشعارات",
                            style: GoogleFonts.cairo(color: Colors.red)),
                      );
                    }

                    // Build unified list of notification items
                    final List<_NotifItem> items = [];

                    // Personal notifications
                    for (final doc in personalSnap.data?.docs ?? []) {
                      final data = doc.data() as Map<String, dynamic>;
                      items.add(_NotifItem(
                        type: data['type']?.toString() ?? '',
                        message: data['message']?.toString() ?? '',
                        senderName: data['senderName']?.toString() ?? '',
                        storeName: data['storeName']?.toString() ?? '',
                        timestamp: data['timestamp'],
                        isRead: data['isRead'] == true,
                        orderId: data['orderId']?.toString(),
                        shopId: data['shopId']?.toString(),
                        docRef: doc.reference,
                        isGlobal: false,
                      ));
                    }

                    // Global broadcast notifications
                    for (final doc in globalSnap.data?.docs ?? []) {
                      final data = doc.data() as Map<String, dynamic>;
                      // Skip if unread filter and user has already dismissed
                      items.add(_NotifItem(
                        type: data['type']?.toString() ?? 'promo',
                        message: data['body']?.toString() ??
                            data['message']?.toString() ??
                            '',
                        senderName:
                            data['senderName']?.toString() ?? 'إدارة Lynk',
                        storeName: data['storeName']?.toString() ?? '',
                        timestamp: data['timestamp'],
                        isRead: true, // Global notifications have no read state
                        orderId: null,
                        shopId: null,
                        docRef: null,
                        isGlobal: true,
                        title: data['title']?.toString(),
                      ));
                    }

                    // Filter unread if needed
                    final filtered = filter.value == 'unread'
                        ? items.where((n) => !n.isRead).toList()
                        : items;

                    // Sort by timestamp descending
                    filtered.sort((a, b) {
                      final aTs = _tsToDateTime(a.timestamp);
                      final bTs = _tsToDateTime(b.timestamp);
                      if (aTs == null && bTs == null) return 0;
                      if (aTs == null) return 1;
                      if (bTs == null) return -1;
                      return bTs.compareTo(aTs);
                    });

                    if (filtered.isEmpty) {
                      return _EmptyState(
                          isUnreadOnly: filter.value == 'unread');
                    }

                    return ListView.builder(
                      padding: EdgeInsets.all(20.w),
                      itemCount: filtered.length,
                      itemBuilder: (ctx, index) {
                        final n = filtered[index];
                        return _NotificationCard(
                          type: n.type,
                          message: n.message,
                          senderName: n.senderName,
                          storeName: n.storeName,
                          timestamp: n.timestamp,
                          isRead: n.isRead,
                          title: n.title,
                          onTap: () {
                            if (!n.isRead && n.docRef != null) {
                              n.docRef!.update({'isRead': true});
                            }
                            // rating_request & order_status → buyer order details
                            if ((n.type == 'rating_request' ||
                                    n.type == 'order_status') &&
                                n.orderId != null &&
                                n.orderId!.isNotEmpty) {
                              context.push('/orders/${n.orderId}');
                            } else if (n.type == 'order' &&
                                n.orderId != null &&
                                n.orderId!.isNotEmpty) {
                              context.push('/merchant/orders/${n.orderId}');
                            }
                          },
                          onDelete: n.docRef != null
                              ? () => n.docRef!.delete()
                              : null,
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  static DateTime? _tsToDateTime(dynamic ts) {
    if (ts == null) return null;
    if (ts is Timestamp) return ts.toDate();
    if (ts is String) return DateTime.tryParse(ts);
    return null;
  }

  Stream<QuerySnapshot> _buildPersonalQuery(String userId, String filter) {
    if (filter == 'unread') {
      return FirebaseFirestore.instance
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .limit(50)
          .snapshots();
    }

    return FirebaseFirestore.instance
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .limit(50)
        .snapshots();
  }

  Stream<QuerySnapshot> _buildGlobalQuery(String userPosition) {
    // Show global notifications matching user's role
    // "all" targets everyone, "stores" targets store owners, "buyers" targets buyers
    return FirebaseFirestore.instance
        .collection('global_notifications')
        .limit(20)
        .snapshots();
  }
}

/// Internal model to unify personal + global notifications
class _NotifItem {
  final String type;
  final String message;
  final String senderName;
  final String storeName;
  final dynamic timestamp;
  final bool isRead;
  final String? orderId;
  final String? shopId;
  final DocumentReference? docRef;
  final bool isGlobal;
  final String? title;

  _NotifItem({
    required this.type,
    required this.message,
    required this.senderName,
    required this.storeName,
    required this.timestamp,
    required this.isRead,
    required this.orderId,
    required this.shopId,
    required this.docRef,
    required this.isGlobal,
    this.title,
  });
}

// ═══════════════════════════════════════════════════════════════════
// FILTER TAB
// ═══════════════════════════════════════════════════════════════════

class _FilterTab extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _FilterTab(
      {required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 10.h),
          decoration: BoxDecoration(
            color: active ? AppColors.primary500 : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(
              fontSize: 14.sp,
              fontWeight: active ? FontWeight.bold : FontWeight.w600,
              color: active ? Colors.white : const Color(0xFF64748B),
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// NOTIFICATION CARD
// ═══════════════════════════════════════════════════════════════════

class _NotificationCard extends StatelessWidget {
  final String type;
  final String message;
  final String senderName;
  final String storeName;
  final dynamic timestamp;
  final bool isRead;
  final VoidCallback onTap;
  final VoidCallback? onDelete;
  final String? title;

  const _NotificationCard({
    required this.type,
    required this.message,
    required this.senderName,
    required this.storeName,
    required this.timestamp,
    required this.isRead,
    required this.onTap,
    this.onDelete,
    this.title,
  });

  HeroIcons get _icon {
    switch (type) {
      case 'order':
        return HeroIcons.shoppingCart;
      case 'rating_request':
        return HeroIcons.star;
      case 'order_status':
        return HeroIcons.truck;
      case 'message':
        return HeroIcons.chatBubbleLeftRight;
      case 'follow':
        return HeroIcons.userPlus;
      case 'promo':
        return HeroIcons.megaphone;
      default:
        return HeroIcons.bell;
    }
  }

  Color get _iconColor {
    switch (type) {
      case 'order':
        return const Color(0xFF10B981);
      case 'rating_request':
        return const Color(0xFFF59E0B);
      case 'order_status':
        return const Color(0xFF3B82F6);
      case 'message':
        return const Color(0xFF3B82F6);
      case 'follow':
        return const Color(0xFF8B5CF6);
      case 'promo':
        return const Color(0xFFF59E0B);
      default:
        return AppColors.primary500;
    }
  }

  String get _displayTitle {
    if (title != null && title!.isNotEmpty) return title!;
    switch (type) {
      case 'order':
        return 'طلب جديد';
      case 'rating_request':
        return '⭐ هل استلمت طلبك؟';
      case 'order_status':
        return 'تحديث حالة الطلب';
      case 'message':
        return 'رسالة جديدة';
      case 'follow':
        return 'متابع جديد';
      case 'promo':
        return 'عرض خاص';
      default:
        return 'إشعار';
    }
  }

  String _formatTime(dynamic ts) {
    if (ts == null) return '';
    DateTime date;
    if (ts is Timestamp) {
      date = ts.toDate();
    } else if (ts is String) {
      date = DateTime.tryParse(ts) ?? DateTime.now();
    } else {
      return '';
    }

    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'الآن';
    if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} دقيقة';
    if (diff.inHours < 24) return 'منذ ${diff.inHours} ساعة';
    if (diff.inDays < 7) return 'منذ ${diff.inDays} يوم';
    return '${date.day}/${date.month}/${date.year}';
  }

  Color get _cardBg => type == 'rating_request' && !isRead
      ? const Color(0xFFFFFBEB)
      : isRead
          ? Colors.white
          : const Color(0xFFEFF6FF);

  Color get _borderColor => type == 'rating_request' && !isRead
      ? const Color(0xFFF59E0B).withValues(alpha: 0.4)
      : isRead
          ? const Color(0xFFF1F5F9)
          : AppColors.primary500.withValues(alpha: 0.3);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.only(bottom: 12.h),
        padding: EdgeInsets.all(15.w),
        decoration: BoxDecoration(
          color: _cardBg,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: _borderColor, width: isRead ? 1 : 1.5),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 5,
                offset: const Offset(0, 2))
          ],
        ),
        child: Row(
          children: [
            if (onDelete != null)
              IconButton(
                onPressed: onDelete,
                icon: const HeroIcon(HeroIcons.trash,
                    size: 20, color: Color(0xFF94A3B8)),
              ),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (!isRead)
                        Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                                color: AppColors.primary500,
                                shape: BoxShape.circle)),
                      Text(_displayTitle,
                          style: GoogleFonts.cairo(
                              fontSize: 15.sp,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF1E293B))),
                    ],
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    message,
                    textAlign: TextAlign.right,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                        fontSize: 13.sp,
                        color: const Color(0xFF64748B),
                        height: 1.5),
                  ),
                  SizedBox(height: 6.h),
                  Text(_formatTime(timestamp),
                      style: GoogleFonts.cairo(
                          fontSize: 11.sp, color: const Color(0xFF94A3B8))),
                ],
              ),
            ),
            SizedBox(width: 15.w),
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                  color: _iconColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle),
              child:
                  Center(child: HeroIcon(_icon, size: 24, color: _iconColor)),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// EMPTY STATE
// ═══════════════════════════════════════════════════════════════════

class _EmptyState extends StatelessWidget {
  final bool isUnreadOnly;
  const _EmptyState({required this.isUnreadOnly});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 40.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: const BoxDecoration(
                  color: Color(0xFFF8FAFC), shape: BoxShape.circle),
              child: const Center(
                  child: HeroIcon(HeroIcons.bellAlert,
                      size: 70, color: Color(0xFFCBD5E1))),
            ),
            SizedBox(height: 20.h),
            Text("لا توجد إشعارات",
                style: GoogleFonts.cairo(
                    fontSize: 20.sp,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF1E293B))),
            SizedBox(height: 8.h),
            Text(
              isUnreadOnly
                  ? "جميع الإشعارات مقروءة!"
                  : "سنرسل لك إشعارات عند وجود تحديثات جديدة",
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                  fontSize: 14.sp, color: const Color(0xFF94A3B8), height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}
