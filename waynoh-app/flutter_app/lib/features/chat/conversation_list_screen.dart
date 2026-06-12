import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart' as hi;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/exceptions/api_exception.dart';
import '../../core/services/chat_service.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/widgets/login_prompt.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class ConversationListScreen extends HookConsumerWidget {
  const ConversationListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final chatService = ref.watch(chatServiceProvider);
    final searchCtrl = useTextEditingController();
    final searchQuery = useState('');
    final searchFocused = useState(false);

    if (!authState.isAuthenticated || authState.user == null) {
      return const LoginPrompt(
        title: 'الرسائل',
        message: 'قم بتسجيل الدخول للوصول إلى رسائلك والتواصل مع المتاجر',
        icon: hi.HeroIcons.chatBubbleLeftRight,
      );
    }

    final userId = authState.user!['id']?.toString() ??
        authState.user!['uid']?.toString() ??
        '';

    final conversationsStream =
        useMemoized(() => chatService.getConversations(userId), [userId]);
    final snap = useStream(conversationsStream);

    final allConversations = snap.data ?? [];
    final filtered = allConversations.where((c) {
      final name = (c['displayName'] ?? '').toString().toLowerCase();
      return name.contains(searchQuery.value.toLowerCase());
    }).toList();

    final unreadCount =
        allConversations.where((c) => (c['unread'] ?? 0) > 0).length;

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FA),
      body: Column(
        children: [
          // ── Header ──────────────────────────────────────────────────────────
          _MessagesHeader(unreadCount: unreadCount),

          // ── Search ──────────────────────────────────────────────────────────
          _SearchBar(
            controller: searchCtrl,
            isFocused: searchFocused.value,
            onFocusChange: (v) => searchFocused.value = v,
            onChanged: (v) => searchQuery.value = v,
          ),

          // ── Unread quick-filter chips ────────────────────────────────────────
          if (allConversations.isNotEmpty)
            _FilterChips(
              totalCount: allConversations.length,
              unreadCount: unreadCount,
            ),

          // ── List ─────────────────────────────────────────────────────────────
          Expanded(
            child: _ConversationBody(
              snap: snap,
              filtered: filtered,
              allEmpty: allConversations.isEmpty,
              chatService: chatService,
              userId: userId,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// HEADER
// ═══════════════════════════════════════════════
class _MessagesHeader extends StatelessWidget {
  final int unreadCount;
  const _MessagesHeader({required this.unreadCount});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primaryLight,
            AppColors.primaryColor,
            AppColors.primaryDark,
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          // decorative orb
          Positioned(
            top: -30,
            left: -30,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 18.h),
              child: Row(
                children: [
                  // new chat button
                  Container(
                    width: 40.w,
                    height: 40.w,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.3)),
                    ),
                    child: const Center(
                      child: hi.HeroIcon(
                        hi.HeroIcons.pencilSquare,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),

                  const Spacer(),

                  // Title + icon
                  Column(
                    children: [
                      Row(
                        children: [
                          const hi.HeroIcon(
                            hi.HeroIcons.chatBubbleLeftRight,
                            color: Colors.white,
                            size: 22,
                          ),
                          SizedBox(width: 8.w),
                          Text(
                            'الرسائل',
                            style: GoogleFonts.cairo(
                              fontSize: 22.sp,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      if (unreadCount > 0) ...[
                        SizedBox(height: 2.h),
                        Text(
                          '$unreadCount محادثة غير مقروءة',
                          style: GoogleFonts.cairo(
                            fontSize: 11.sp,
                            color: Colors.white.withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ],
                  ),

                  const Spacer(),
                  SizedBox(width: 40.w), // balance
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// SEARCH BAR
// ═══════════════════════════════════════════════
class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final bool isFocused;
  final ValueChanged<bool> onFocusChange;
  final ValueChanged<String> onChanged;

  const _SearchBar({
    required this.controller,
    required this.isFocused,
    required this.onFocusChange,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 6.h),
      child: Focus(
        onFocusChange: onFocusChange,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 48.h,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(
              color: isFocused ? AppColors.primaryColor : AppColors.neutral200,
              width: isFocused ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: (isFocused ? AppColors.primaryColor : Colors.black)
                    .withValues(alpha: isFocused ? 0.1 : 0.04),
                blurRadius: isFocused ? 12 : 4,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              SizedBox(width: 14.w),
              hi.HeroIcon(
                hi.HeroIcons.magnifyingGlass,
                size: 18,
                color:
                    isFocused ? AppColors.primaryColor : AppColors.neutral400,
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: TextField(
                  controller: controller,
                  onChanged: onChanged,
                  textAlign: TextAlign.right,
                  style: GoogleFonts.cairo(
                    fontSize: 14.sp,
                    color: AppColors.neutral900,
                  ),
                  decoration: InputDecoration(
                    hintText: 'بحث في المحادثات...',
                    hintStyle: GoogleFonts.cairo(
                      color: AppColors.neutral400,
                      fontSize: 14.sp,
                    ),
                    border: InputBorder.none,
                  ),
                ),
              ),
              if (controller.text.isNotEmpty)
                GestureDetector(
                  onTap: () {
                    controller.clear();
                    onChanged('');
                  },
                  child: Padding(
                    padding: EdgeInsets.only(right: 10.w),
                    child: const hi.HeroIcon(
                      hi.HeroIcons.xCircle,
                      size: 18,
                      color: AppColors.neutral400,
                    ),
                  ),
                ),
              SizedBox(width: 10.w),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// FILTER CHIPS
// ═══════════════════════════════════════════════
class _FilterChips extends StatelessWidget {
  final int totalCount;
  final int unreadCount;
  const _FilterChips({required this.totalCount, required this.unreadCount});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 6.h, right: 16.w, left: 16.w),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          _Chip(
            label: 'الكل ($totalCount)',
            isActive: true,
            color: AppColors.primaryColor,
          ),
          if (unreadCount > 0) ...[
            SizedBox(width: 8.w),
            _Chip(
              label: 'غير مقروءة ($unreadCount)',
              isActive: false,
              color: AppColors.accentDark,
            ),
          ],
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool isActive;
  final Color color;
  const _Chip(
      {required this.label, required this.isActive, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: isActive ? color : Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: isActive ? color : AppColors.neutral200),
      ),
      child: Text(
        label,
        style: GoogleFonts.cairo(
          fontSize: 12.sp,
          fontWeight: FontWeight.w700,
          color: isActive ? Colors.white : AppColors.neutral500,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// CONVERSATION BODY
// ═══════════════════════════════════════════════
class _ConversationBody extends StatelessWidget {
  final AsyncSnapshot<List<Map<String, dynamic>>> snap;
  final List<Map<String, dynamic>> filtered;
  final bool allEmpty;
  final ChatService chatService;
  final String userId;

  const _ConversationBody({
    required this.snap,
    required this.filtered,
    required this.allEmpty,
    required this.chatService,
    required this.userId,
  });

  @override
  Widget build(BuildContext context) {
    if (snap.hasError) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const hi.HeroIcon(hi.HeroIcons.exclamationCircle,
                size: 48, color: AppColors.neutral300),
            SizedBox(height: 12.h),
            Text('تعذّر تحميل الرسائل',
                style: GoogleFonts.cairo(
                    color: AppColors.neutral500, fontSize: 14.sp)),
          ],
        ),
      );
    }

    if (snap.connectionState == ConnectionState.waiting) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primaryColor),
      );
    }

    if (allEmpty) {
      return const _EmptyState();
    }

    if (filtered.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const hi.HeroIcon(hi.HeroIcons.magnifyingGlass,
                size: 48, color: AppColors.neutral300),
            SizedBox(height: 12.h),
            Text('لا نتائج مطابقة',
                style: GoogleFonts.cairo(
                    color: AppColors.neutral500, fontSize: 14.sp)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.fromLTRB(12.w, 8.h, 12.w, 100.h),
      itemCount: filtered.length,
      itemBuilder: (ctx, index) {
        final chat = filtered[index];
        return _ConversationCard(
          chat: chat,
          chatService: chatService,
          userId: userId,
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════
// CONVERSATION CARD
// ═══════════════════════════════════════════════
class _ConversationCard extends StatelessWidget {
  final Map<String, dynamic> chat;
  final ChatService chatService;
  final String userId;

  const _ConversationCard({
    required this.chat,
    required this.chatService,
    required this.userId,
  });

  @override
  Widget build(BuildContext context) {
    final hasUnread = (chat['unread'] ?? 0) > 0;
    final unreadCount = chat['unread'] ?? 0;
    final name = chat['displayName'] ?? '';
    final lastMsg = chat['lastMessage'] ?? '';
    final hasAvatar = chat['displayAvatar'] != null;
    final initial = name.isNotEmpty ? name[0] : '؟';

    DateTime? time;
    try {
      if (chat['updatedAt'] != null) {
        time = chat['updatedAt'] is DateTime
            ? chat['updatedAt']
            : (chat['updatedAt'] as dynamic).toDate();
      }
    } catch (_) {}

    final timeStr = time != null ? DateFormat.jm('ar_JO').format(time) : '';

    return GestureDetector(
      onTap: () {
        final participants = List<String>.from(chat['participants'] ?? []);
        String? recipientId;
        if (participants.isNotEmpty) {
          recipientId = participants.firstWhere(
            (id) => id != userId,
            orElse: () => '',
          );
          if (recipientId.isEmpty) recipientId = null;
        }
        context.push('/chat/${chat['id']}', extra: {
          'title': chat['displayName'],
          'avatar': chat['displayAvatar'],
          'recipientId': recipientId,
        });
      },
      child: Container(
        margin: EdgeInsets.only(bottom: 10.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(
            color: hasUnread
                ? AppColors.primaryColor.withValues(alpha: 0.25)
                : AppColors.neutral100,
            width: hasUnread ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: hasUnread ? 0.07 : 0.04),
              blurRadius: hasUnread ? 12 : 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
          child: Directionality(
            textDirection: ui.TextDirection.rtl,
            child: Row(
              children: [
                // Avatar
                Stack(
                  children: [
                    Container(
                      width: 54.w,
                      height: 54.w,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: hasAvatar
                            ? null
                            : const LinearGradient(
                                colors: [
                                  AppColors.primaryLight,
                                  AppColors.primaryColor,
                                ],
                              ),
                        color: hasAvatar ? null : null,
                        image: hasAvatar
                            ? DecorationImage(
                                image: NetworkImage(chat['displayAvatar']),
                                fit: BoxFit.cover)
                            : null,
                        boxShadow: [
                          BoxShadow(
                            color:
                                AppColors.primaryColor.withValues(alpha: 0.2),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: hasAvatar
                          ? null
                          : Center(
                              child: Text(
                                initial,
                                style: GoogleFonts.cairo(
                                  fontSize: 20.sp,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                    ),
                    // Online / unread indicator
                    if (hasUnread)
                      Positioned(
                        left: 0,
                        bottom: 0,
                        child: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: AppColors.primaryColor,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                        ),
                      ),
                  ],
                ),

                SizedBox(width: 12.w),

                // Name + message
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              name,
                              style: GoogleFonts.cairo(
                                fontSize: 15.sp,
                                fontWeight: hasUnread
                                    ? FontWeight.w900
                                    : FontWeight.w700,
                                color: AppColors.neutral900,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            timeStr,
                            style: GoogleFonts.cairo(
                              fontSize: 11.sp,
                              color: hasUnread
                                  ? AppColors.primaryColor
                                  : AppColors.neutral400,
                              fontWeight: hasUnread
                                  ? FontWeight.w700
                                  : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 5.h),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              lastMsg,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.right,
                              style: GoogleFonts.cairo(
                                fontSize: 13.sp,
                                color: hasUnread
                                    ? AppColors.neutral700
                                    : AppColors.neutral400,
                                fontWeight: hasUnread
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                              ),
                            ),
                          ),
                          if (unreadCount > 0)
                            Container(
                              margin: EdgeInsets.only(right: 8.w),
                              padding: EdgeInsets.symmetric(
                                  horizontal: 7.w, vertical: 3.h),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    AppColors.primaryLight,
                                    AppColors.primaryColor,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(20.r),
                              ),
                              child: Text(
                                '$unreadCount',
                                style: GoogleFonts.cairo(
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),

                SizedBox(width: 6.w),

                // Delete
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    var isDeleting = false;
                    showDialog(
                      context: context,
                      builder: (ctx) => StatefulBuilder(
                        builder: (ctx2, setDialogState) => Directionality(
                          textDirection: ui.TextDirection.rtl,
                          child: AlertDialog(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18.r),
                            ),
                            title: Row(
                              children: [
                                const hi.HeroIcon(
                                  hi.HeroIcons.trash,
                                  size: 20,
                                  color: AppColors.errorColor,
                                ),
                                SizedBox(width: 8.w),
                                Text(
                                  'حذف المحادثة',
                                  style: GoogleFonts.cairo(
                                      fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            content: Text(
                              'هل تريد حذف هذه المحادثة نهائياً؟',
                              style: GoogleFonts.cairo(),
                            ),
                            actions: [
                              TextButton(
                                onPressed: isDeleting
                                    ? null
                                    : () => Navigator.pop(ctx2),
                                child: Text('إلغاء',
                                    style: GoogleFonts.cairo(
                                        color: AppColors.neutral500)),
                              ),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.errorColor,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10.r),
                                  ),
                                ),
                                onPressed: isDeleting
                                    ? null
                                    : () async {
                                        isDeleting = true;
                                        setDialogState(() {});
                                        try {
                                          final queued = await chatService
                                              .deleteChat(
                                                  chat['id'] as String);
                                          if (!ctx2.mounted) return;
                                          Navigator.of(ctx2).pop();
                                          if (!context.mounted) return;
                                          final snackText = queued
                                              ? 'جاري حذف المحادثة في الخلفية… ستختفي من القائمة قريباً'
                                              : 'تم حذف المحادثة';
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                snackText,
                                                style: GoogleFonts.cairo(),
                                              ),
                                            ),
                                          );
                                        } catch (e) {
                                          if (!context.mounted) return;
                                          final msg = e is ApiException
                                              ? e.arabicMessage
                                              : 'تعذّر حذف المحادثة';
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                msg,
                                                style: GoogleFonts.cairo(),
                                              ),
                                            ),
                                          );
                                        } finally {
                                          isDeleting = false;
                                          if (ctx2.mounted) {
                                            setDialogState(() {});
                                          }
                                        }
                                      },
                                child: isDeleting
                                    ? SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text('حذف',
                                        style: GoogleFonts.cairo(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                  child: Container(
                    width: 34.w,
                    height: 34.w,
                    decoration: const BoxDecoration(
                      color: AppColors.error50,
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: hi.HeroIcon(
                        hi.HeroIcons.trash,
                        size: 16,
                        color: AppColors.errorColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// EMPTY STATE
// ═══════════════════════════════════════════════
class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 40.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100.w,
              height: 100.w,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary50, Colors.white],
                ),
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primary100, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryColor.withValues(alpha: 0.1),
                    blurRadius: 20,
                  ),
                ],
              ),
              child: const Center(
                child: hi.HeroIcon(
                  hi.HeroIcons.chatBubbleLeftRight,
                  size: 44,
                  color: AppColors.primaryColor,
                ),
              ),
            ),
            SizedBox(height: 20.h),
            Text(
              'لا توجد محادثات',
              style: GoogleFonts.cairo(
                fontSize: 20.sp,
                fontWeight: FontWeight.w900,
                color: AppColors.neutral800,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              'تواصل مع متاجرك المفضلة\nوابدأ المحادثة الآن!',
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                fontSize: 14.sp,
                color: AppColors.neutral400,
                height: 1.6,
              ),
            ),
            SizedBox(height: 24.h),
            GestureDetector(
              onTap: () => context.go('/stores'),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 12.h),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      AppColors.primaryLight,
                      AppColors.primaryColor,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16.r),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryColor.withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const hi.HeroIcon(
                      hi.HeroIcons.buildingStorefront,
                      color: Colors.white,
                      size: 18,
                    ),
                    SizedBox(width: 8.w),
                    Text(
                      'استكشف المتاجر',
                      style: GoogleFonts.cairo(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
