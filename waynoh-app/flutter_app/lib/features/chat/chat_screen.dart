import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart' as hi;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/api_providers.dart'; // chatApiProvider
import '../../core/services/chat_service.dart';
import '../../core/theme/app_colors.dart';

class ChatScreen extends HookConsumerWidget {
  final String chatId;
  final String? title;
  final String? avatar;
  final String? recipientId;
  final String? linkedOrderId;
  /// When a merchant opens a chat the effective sender is the store, not the
  /// personal uid.  Pass the store-id here so that messages and markAsRead
  /// use the correct participant key.
  final String? senderIdOverride;

  const ChatScreen({
    super.key,
    required this.chatId,
    this.title,
    this.avatar,
    this.recipientId,
    this.linkedOrderId,
    this.senderIdOverride,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final chatService = ref.watch(chatServiceProvider);
    final msgCtrl = useTextEditingController();
    final scrollCtrl = useScrollController();
    final isSending = useState(false);
    final hasText = useState(false);
    final otherIsTyping = useState(false);
    final orderSummary = useState<Map<String, dynamic>?>(null);
    final orderLoading = useState(true);

    if (authState.user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final userId =
        (authState.user!['id'] ?? authState.user!['uid'] ?? '').toString();
    // effectiveSenderId: use senderIdOverride (store id for merchants) when
    // provided, otherwise fall back to the authenticated user's uid.
    final effectiveSenderId = senderIdOverride ?? userId;

    final messagesStream =
        useMemoized(() => chatService.getMessages(chatId), [chatId]);
    final snap = useStream(messagesStream);

    // Load linked order
    useEffect(() {
      Future.microtask(() async {
        try {
          final data =
              await ref.read(chatApiProvider).getChatOrder(chatId);
          if (data['order'] != null) {
            orderSummary.value = data['order'] as Map<String, dynamic>;
          }
        } catch (_) {}
        orderLoading.value = false;
      });
      return null;
    }, [chatId]);

    useEffect(() {
      chatService.setTypingStatus(chatId, effectiveSenderId, false);
      return null;
    }, [chatId, effectiveSenderId]);

    useEffect(() {
      if (snap.hasData && snap.data!.isNotEmpty) {
        Future.microtask(() {
          if (scrollCtrl.hasClients) {
            scrollCtrl.animateTo(
              scrollCtrl.position.maxScrollExtent,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
            );
          }
          // Use effectiveSenderId so merchants mark the store's unread count
          chatService.markAsRead(chatId, effectiveSenderId);
        });
      }
      return null;
    }, [snap.data?.length]);

    // ── Resolve recipientId ──────────────────────────────────────────────────
    Future<String?> resolveRecipient() async {
      if (recipientId != null) return recipientId;
      if (snap.data != null && snap.data!.isNotEmpty) {
        final other = snap.data!
            .firstWhere((m) => m['senderId'] != userId, orElse: () => {});
        if (other.isNotEmpty) return other['senderId'];
      }
      try {
        final doc = await FirebaseFirestore.instance
            .collection('chats')
            .doc(chatId)
            .get();
        if (doc.exists) {
          final parts = List<String>.from(doc.data()?['participants'] ?? []);
          final id = parts.firstWhere((id) => id != userId, orElse: () => '');
          if (id.isNotEmpty) return id;
        }
      } catch (_) {}
      return null;
    }

    // ── Send message ─────────────────────────────────────────────────────────
    Future<void> handleSend() async {
      final text = msgCtrl.text.trim();
      if (text.isEmpty || isSending.value) return;
      isSending.value = true;
      msgCtrl.clear();
      hasText.value = false;
      chatService.setTypingStatus(chatId, userId, false);
      final rid = await resolveRecipient();
      if (rid == null) {
        isSending.value = false;
        return;
      }
      await chatService.sendMessage(
        chatId: chatId,
        senderId: effectiveSenderId,
        recipientId: rid,
        text: text,
      );
      isSending.value = false;
    }

    // ── Pick & send image ────────────────────────────────────────────────────
    Future<void> handlePickImage() async {
      final picker = ImagePicker();
      final image =
          await picker.pickImage(source: ImageSource.gallery, imageQuality: 60);
      if (image == null) return;
      final imageUrl = await chatService.uploadChatImage(chatId, image);
      final rid = await resolveRecipient();
      if (rid != null) {
        await chatService.sendMessage(
          chatId: chatId,
          senderId: effectiveSenderId,
          recipientId: rid,
          imageUrl: imageUrl,
        );
      }
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FA),
      appBar: _buildAppBar(context, ref, otherIsTyping.value),
      body: Column(
        children: [
          // Order Banner
          if (!orderLoading.value && orderSummary.value != null)
            _OrderBanner(
              summary: orderSummary.value!,
              onTap: () {
                final oid = orderSummary.value!['id']?.toString() ?? '';
                if (oid.isNotEmpty) context.push('/orders/$oid');
              },
            ),

          // Messages
          Expanded(
            child: _MessagesArea(
              snap: snap,
              userId: userId,
              scrollCtrl: scrollCtrl,
            ),
          ),

          // Input
          _InputBar(
            controller: msgCtrl,
            chatId: chatId,
            userId: effectiveSenderId,
            chatService: chatService,
            hasText: hasText,
            isSending: isSending.value,
            onSend: handleSend,
            onPickImage: handlePickImage,
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(
      BuildContext context, WidgetRef ref, bool otherTyping) {
    return PreferredSize(
      preferredSize: const Size.fromHeight(70),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.primaryLight, AppColors.primaryColor],
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
          ),
          boxShadow: [
            BoxShadow(
              color: Color(0x22000000),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 8.w),
            child: Row(
              children: [
                // Back button
                IconButton(
                  onPressed: () => context.pop(),
                  icon: const hi.HeroIcon(
                    hi.HeroIcons.arrowRight,
                    color: Colors.white,
                    size: 22,
                  ),
                ),

                // Avatar
                GestureDetector(
                  onTap: () {
                    String? storeId = recipientId;
                    if (storeId == null && chatId.contains('_')) {
                      final parts = chatId.split('_');
                      final uid = (ref.read(authProvider).user?['id'] ??
                              ref.read(authProvider).user?['uid'])
                          ?.toString();
                      if (uid != null && parts.length == 2) {
                        storeId = parts[0] == uid ? parts[1] : parts[0];
                      }
                    }
                    if (storeId != null) context.push('/store/$storeId');
                  },
                  child: Stack(
                    children: [
                      Container(
                        width: 42.w,
                        height: 42.w,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.2),
                          border: Border.all(
                              color: Colors.white.withValues(alpha: 0.5),
                              width: 2),
                          image: avatar != null
                              ? DecorationImage(
                                  image: NetworkImage(avatar!),
                                  fit: BoxFit.cover)
                              : null,
                        ),
                        child: avatar == null
                            ? Center(
                                child: Text(
                                  (title?.isNotEmpty == true) ? title![0] : '؟',
                                  style: GoogleFonts.cairo(
                                    color: Colors.white,
                                    fontSize: 18.sp,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              )
                            : null,
                      ),
                      // Online dot
                      Positioned(
                        left: 0,
                        bottom: 0,
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(width: 12.w),

                // Name + Status
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        title ?? 'المحادثة',
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                      Row(
                        children: [
                          if (otherTyping) ...[
                            _TypingDots(),
                            SizedBox(width: 6.w),
                            Text(
                              'يكتب الآن...',
                              style: GoogleFonts.cairo(
                                fontSize: 11.sp,
                                color: Colors.white.withValues(alpha: 0.9),
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ] else ...[
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: Color(0xFF10B981),
                                shape: BoxShape.circle,
                              ),
                            ),
                            SizedBox(width: 5.w),
                            Text(
                              'متصل الآن',
                              style: GoogleFonts.cairo(
                                fontSize: 11.sp,
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),

                // Reserve trailing space for symmetry with leading IconButton (visual balance).
                SizedBox(width: 48.w),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// MESSAGES AREA
// ═══════════════════════════════════════════════
class _MessagesArea extends StatelessWidget {
  final AsyncSnapshot<List<Map<String, dynamic>>> snap;
  final String userId;
  final ScrollController scrollCtrl;

  const _MessagesArea({
    required this.snap,
    required this.userId,
    required this.scrollCtrl,
  });

  @override
  Widget build(BuildContext context) {
    if (snap.hasError) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const hi.HeroIcon(
              hi.HeroIcons.exclamationCircle,
              size: 48,
              color: AppColors.neutral300,
            ),
            SizedBox(height: 12.h),
            Text(
              'حدث خطأ في تحميل الرسائل',
              style: GoogleFonts.cairo(color: AppColors.neutral500),
            ),
          ],
        ),
      );
    }

    if (snap.connectionState == ConnectionState.waiting) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primaryColor),
      );
    }

    final messages = snap.data ?? [];

    if (messages.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80.w,
              height: 80.w,
              decoration: const BoxDecoration(
                color: AppColors.primary50,
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: hi.HeroIcon(
                  hi.HeroIcons.chatBubbleLeftRight,
                  size: 36,
                  color: AppColors.primaryColor,
                ),
              ),
            ),
            SizedBox(height: 16.h),
            Text(
              'ابدأ المحادثة',
              style: GoogleFonts.cairo(
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.neutral700,
              ),
            ),
            SizedBox(height: 6.h),
            Text(
              'أرسل رسالتك الأولى الآن 👋',
              style: GoogleFonts.cairo(
                fontSize: 13.sp,
                color: AppColors.neutral400,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      controller: scrollCtrl,
      padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 8.h),
      itemCount: messages.length,
      itemBuilder: (ctx, index) {
        final msg = messages[index];
        final isMe = msg['senderId'] == userId;
        // Show date divider if day changes
        final showDate = index == 0 ||
            !_isSameDay(messages[index - 1]['timestamp'], msg['timestamp']);

        return Column(
          children: [
            if (showDate) _DateDivider(timestamp: msg['timestamp']),
            _MessageBubble(message: msg, isMe: isMe),
          ],
        );
      },
    );
  }

  bool _isSameDay(dynamic a, dynamic b) {
    if (a == null || b == null) return false;
    try {
      final da = (a as Timestamp).toDate();
      final db = (b as Timestamp).toDate();
      return da.year == db.year && da.month == db.month && da.day == db.day;
    } catch (_) {
      return true;
    }
  }
}

// ═══════════════════════════════════════════════
// DATE DIVIDER
// ═══════════════════════════════════════════════
class _DateDivider extends StatelessWidget {
  final dynamic timestamp;
  const _DateDivider({this.timestamp});

  String _label() {
    if (timestamp == null) return '';
    try {
      final d = (timestamp as Timestamp).toDate();
      final now = DateTime.now();
      if (d.year == now.year && d.month == now.month && d.day == now.day) {
        return 'اليوم';
      }
      final yesterday = now.subtract(const Duration(days: 1));
      if (d.year == yesterday.year &&
          d.month == yesterday.month &&
          d.day == yesterday.day) {
        return 'أمس';
      }
      return DateFormat('d MMM y', 'ar').format(d);
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = _label();
    if (label.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 12.h),
      child: Row(
        children: [
          const Expanded(
              child: Divider(
                  color: AppColors.neutral200, thickness: 1, endIndent: 12)),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20.r),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 4,
                ),
              ],
            ),
            child: Text(
              label,
              style: GoogleFonts.cairo(
                fontSize: 11.sp,
                color: AppColors.neutral500,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const Expanded(
              child: Divider(
                  color: AppColors.neutral200, thickness: 1, indent: 12)),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// MESSAGE BUBBLE
// ═══════════════════════════════════════════════
class _MessageBubble extends StatelessWidget {
  final Map<String, dynamic> message;
  final bool isMe;
  const _MessageBubble({required this.message, required this.isMe});

  String _formatTime(dynamic timestamp) {
    if (timestamp == null) return '';
    try {
      final d = (timestamp as Timestamp).toDate();
      return DateFormat('h:mm a').format(d);
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = message['imageUrl'] != null;
    final isSeen = (message['seenBy'] as List?)?.length != null &&
        (message['seenBy'] as List).length > 1;
    final time = _formatTime(message['timestamp']);

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(bottom: 10.h),
        constraints:
            BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
        child: Column(
          crossAxisAlignment:
              isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            // Bubble
            Container(
              decoration: BoxDecoration(
                gradient: isMe
                    ? const LinearGradient(
                        colors: [
                          AppColors.primaryLight,
                          AppColors.primaryColor,
                        ],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      )
                    : null,
                color: isMe ? null : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: isMe
                      ? const Radius.circular(18)
                      : const Radius.circular(4),
                  bottomRight: isMe
                      ? const Radius.circular(4)
                      : const Radius.circular(18),
                ),
                boxShadow: [
                  BoxShadow(
                    color: (isMe ? AppColors.primaryColor : Colors.black)
                        .withValues(alpha: 0.08),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: hasImage
                  ? ClipRRect(
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(18),
                        topRight: const Radius.circular(18),
                        bottomLeft: isMe
                            ? const Radius.circular(18)
                            : const Radius.circular(4),
                        bottomRight: isMe
                            ? const Radius.circular(4)
                            : const Radius.circular(18),
                      ),
                      child: Image.network(
                        message['imageUrl'],
                        width: 230,
                        height: 230,
                        fit: BoxFit.cover,
                      ),
                    )
                  : Padding(
                      padding: EdgeInsets.symmetric(
                          horizontal: 14.w, vertical: 10.h),
                      child: Text(
                        message['text'] ?? '',
                        style: GoogleFonts.cairo(
                          fontSize: 14.sp,
                          color: isMe ? Colors.white : AppColors.neutral900,
                          height: 1.5,
                        ),
                      ),
                    ),
            ),

            // Time + read status
            Padding(
              padding: EdgeInsets.only(
                  top: 4.h, right: isMe ? 2.w : 0, left: isMe ? 0 : 2.w),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    time,
                    style: GoogleFonts.cairo(
                      fontSize: 10.sp,
                      color: AppColors.neutral400,
                    ),
                  ),
                  if (isMe) ...[
                    SizedBox(width: 4.w),
                    hi.HeroIcon(
                      isSeen ? hi.HeroIcons.checkBadge : hi.HeroIcons.check,
                      size: 13,
                      color:
                          isSeen ? AppColors.accentDark : AppColors.neutral300,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// INPUT BAR
// ═══════════════════════════════════════════════
class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final String chatId;
  final String userId;
  final ChatService chatService;
  final ValueNotifier<bool> hasText;
  final bool isSending;
  final VoidCallback onSend;
  final VoidCallback onPickImage;

  const _InputBar({
    required this.controller,
    required this.chatId,
    required this.userId,
    required this.chatService,
    required this.hasText,
    required this.isSending,
    required this.onSend,
    required this.onPickImage,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          12.w, 10.h, 12.w, MediaQuery.of(context).padding.bottom + 10.h),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Attach image
          GestureDetector(
            onTap: onPickImage,
            child: Container(
              width: 40.w,
              height: 40.w,
              margin: EdgeInsets.only(bottom: 2.h),
              decoration: const BoxDecoration(
                color: AppColors.primary50,
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: hi.HeroIcon(
                  hi.HeroIcons.photo,
                  color: AppColors.primaryColor,
                  size: 20,
                ),
              ),
            ),
          ),

          SizedBox(width: 8.w),

          // Text field
          Expanded(
            child: Container(
              constraints: BoxConstraints(maxHeight: 120.h),
              decoration: BoxDecoration(
                color: const Color(0xFFF4F6FA),
                borderRadius: BorderRadius.circular(22.r),
                border: Border.all(color: AppColors.neutral200, width: 1),
              ),
              child: TextField(
                controller: controller,
                onChanged: (v) {
                  hasText.value = v.trim().isNotEmpty;
                  chatService.setTypingStatus(chatId, userId, v.isNotEmpty);
                },
                onSubmitted: (_) => onSend(),
                textAlign: TextAlign.right,
                maxLines: 5,
                minLines: 1,
                style: GoogleFonts.cairo(
                  fontSize: 14.sp,
                  color: AppColors.neutral900,
                ),
                decoration: InputDecoration(
                  hintText: 'اكتب رسالتك...',
                  hintStyle: GoogleFonts.cairo(
                    color: AppColors.neutral400,
                    fontSize: 14.sp,
                  ),
                  border: InputBorder.none,
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
                ),
              ),
            ),
          ),

          SizedBox(width: 8.w),

          // Send button
          ValueListenableBuilder<bool>(
            valueListenable: hasText,
            builder: (_, has, __) {
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeInOut,
                width: 44.w,
                height: 44.w,
                decoration: BoxDecoration(
                  gradient: has
                      ? const LinearGradient(
                          colors: [
                            AppColors.primaryLight,
                            AppColors.primaryColor,
                          ],
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                        )
                      : null,
                  color: has ? null : AppColors.neutral100,
                  shape: BoxShape.circle,
                  boxShadow: has
                      ? [
                          BoxShadow(
                            color:
                                AppColors.primaryColor.withValues(alpha: 0.4),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: GestureDetector(
                  onTap: has && !isSending ? onSend : null,
                  child: Center(
                    child: isSending
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: has ? Colors.white : AppColors.neutral400,
                            ),
                          )
                        : hi.HeroIcon(
                            hi.HeroIcons.paperAirplane,
                            size: 20,
                            color: has ? Colors.white : AppColors.neutral400,
                          ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// TYPING DOTS ANIMATION
// ═══════════════════════════════════════════════
class _TypingDots extends StatefulWidget {
  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final offset = ((_ctrl.value * 3 - i) % 1).clamp(0.0, 1.0);
            final opacity =
                (offset < 0.5 ? offset * 2 : (1 - offset) * 2).clamp(0.3, 1.0);
            return Container(
              width: 5,
              height: 5,
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: opacity),
                shape: BoxShape.circle,
              ),
            );
          }),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════
// ORDER BANNER
// ═══════════════════════════════════════════════
class _OrderBanner extends StatelessWidget {
  final Map<String, dynamic> summary;
  final VoidCallback onTap;
  const _OrderBanner({required this.summary, required this.onTap});

  String _statusAr(String s) {
    switch (s.toLowerCase()) {
      case 'pending':
        return 'قيد الانتظار';
      case 'confirmed':
        return 'مؤكد';
      case 'shipped':
        return 'قيد الشحن';
      case 'delivered':
        return 'تم التوصيل';
      case 'cancelled':
        return 'ملغي';
      default:
        return s;
    }
  }

  @override
  Widget build(BuildContext context) {
    final oid = summary['id']?.toString() ?? '';
    final status = summary['status']?.toString() ?? '';
    final total = (summary['total_price'] as num?)?.toDouble() ?? 0.0;
    final currency = summary['currency']?.toString() ?? 'JOD';
    final count = (summary['items_count'] as num?)?.toInt() ?? 0;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.fromLTRB(12.w, 8.h, 12.w, 4.h),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.primary50, Colors.white],
            begin: Alignment.centerRight,
            end: Alignment.centerLeft,
          ),
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: AppColors.primary100),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryColor.withValues(alpha: 0.06),
              blurRadius: 8,
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 36.w,
              height: 36.w,
              decoration: BoxDecoration(
                color: AppColors.primaryColor,
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: const Center(
                child: Icon(Icons.receipt_long_rounded,
                    color: Colors.white, size: 20),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'طلب #${oid.length > 8 ? oid.substring(0, 8) : oid}',
                    style: GoogleFonts.cairo(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryColor,
                    ),
                  ),
                  Text(
                    '${_statusAr(status)} • $count منتج • ${total.toStringAsFixed(2)} $currency',
                    style: GoogleFonts.cairo(
                      fontSize: 11.sp,
                      color: AppColors.neutral500,
                    ),
                  ),
                ],
              ),
            ),
            const hi.HeroIcon(
              hi.HeroIcons.chevronLeft,
              size: 16,
              color: AppColors.primaryColor,
            ),
          ],
        ),
      ),
    );
  }
}
