import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/exceptions/api_exception.dart';
import '../../../core/services/chat_service.dart';
import 'presentation/providers/merchant_repository_provider.dart';
import '../../../core/theme/app_colors.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class MerchantMessagesScreen extends HookConsumerWidget {
  const MerchantMessagesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final chatService = ref.watch(chatServiceProvider);
    final user = authState.user;

    final isLoading = useState(true);
    final storeId = useState<String?>(null);
    final searchQuery = useState('');

    Future<void> initMerchantChats() async {
      if (user == null) return;
      try {
        final uid = user['uid'] ?? user['id'] ?? '';
        final result =
            await ref.read(merchantRepositoryProvider).getMyStore(uid);
        result.fold(
          (_) {},
          (store) => storeId.value = store['id']?.toString(),
        );
      } catch (e) {
        debugPrint('Error initializing merchant messages: $e');
      } finally {
        isLoading.value = false;
      }
    }

    useEffect(() {
      initMerchantChats();
      return null;
    }, [user != null]);

    // Use the store ID for filtering conversations
    final conversationsStream = useMemoized(
        () => storeId.value != null
            ? chatService.getConversations(storeId.value!)
            : Stream.value(<Map<String, dynamic>>[]),
        [storeId.value]);
    final conversationsSnapshot = useStream(conversationsStream);

    final conversations = conversationsSnapshot.data ?? [];
    final filteredConversations = conversations.where((chat) {
      final name = (chat['displayName'] ?? '').toString().toLowerCase();
      return name.contains(searchQuery.value.toLowerCase());
    }).toList();

    if (isLoading.value) {
      return const Scaffold(
          body: Center(
              child: CircularProgressIndicator(color: AppColors.primary500)));
    }

    if (storeId.value == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text("لم يتم العثور على متجر لهذا الحساب")),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text(
          "الرسائل",
          style: GoogleFonts.cairo(
              fontWeight: FontWeight.bold,
              fontSize: 17.sp,
              color: const Color(0xFF1E293B)),
        ),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_forward, color: Color(0xFF1E293B)),
        ),
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 15.h),
            child: Container(
              height: 45,
              decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12.r)),
              child: Row(
                children: [
                  SizedBox(width: 15.w),
                  const HeroIcon(HeroIcons.magnifyingGlass,
                      size: 20, color: Color(0xFF94A3B8)),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: TextField(
                      onChanged: (v) => searchQuery.value = v,
                      textAlign: TextAlign.right,
                      style: GoogleFonts.cairo(fontSize: 14.sp),
                      decoration: const InputDecoration(
                        hintText: "بحث في المحادثات...",
                        hintStyle: TextStyle(color: Color(0xFF94A3B8)),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  SizedBox(width: 15.w),
                ],
              ),
            ),
          ),

          Expanded(
            child: conversationsSnapshot.hasError
                ? Center(
                    child: Text("حدث خطأ ما: ${conversationsSnapshot.error}"))
                : conversationsSnapshot.connectionState ==
                        ConnectionState.waiting
                    ? const Center(child: CircularProgressIndicator())
                    : filteredConversations.isEmpty
                        ? const _EmptyState()
                        : ListView.separated(
                            padding: EdgeInsets.only(bottom: 20.h),
                            itemCount: filteredConversations.length,
                            separatorBuilder: (ctx, i) => const Divider(
                                height: 1, color: Color(0xFFF1F5F9)),
                            itemBuilder: (ctx, index) {
                              final chat = filteredConversations[index];
                              return _ConversationTile(
                                chat: chat,
                                currentStoreId: storeId.value!,
                                chatService: chatService,
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}

Future<void> _showMerchantDeleteChatDialog(
  BuildContext context,
  ChatService chatService,
  Map<String, dynamic> chat,
) {
  var isDeleting = false;
  return showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx2, setDialogState) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          title: Row(
            children: [
              const HeroIcon(HeroIcons.trash,
                  size: 20, color: AppColors.errorColor),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  'حذف المحادثة',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: Text(
            'هل تريد حذف هذه المحادثة نهائياً؟',
            style: GoogleFonts.cairo(),
          ),
          actions: [
            TextButton(
              onPressed:
                  isDeleting ? null : () => Navigator.pop(ctx2),
              child: Text(
                'إلغاء',
                style: GoogleFonts.cairo(color: const Color(0xFF64748B)),
              ),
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
                            .deleteChat(chat['id'] as String);
                        if (!ctx2.mounted) return;
                        Navigator.of(ctx2).pop();
                        if (!context.mounted) return;
                        final snackText = queued
                            ? 'جاري حذف المحادثة في الخلفية… ستختفي من القائمة قريباً'
                            : 'تم حذف المحادثة';
                        ScaffoldMessenger.of(context).showSnackBar(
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
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              msg,
                              style: GoogleFonts.cairo(),
                            ),
                          ),
                        );
                      } finally {
                        isDeleting = false;
                        if (ctx2.mounted) setDialogState(() {});
                      }
                    },
              child: isDeleting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      'حذف',
                      style: GoogleFonts.cairo(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ConversationTile extends StatelessWidget {
  final Map<String, dynamic> chat;
  final String currentStoreId;
  final ChatService chatService;

  const _ConversationTile({
    required this.chat,
    required this.currentStoreId,
    required this.chatService,
  });

  @override
  Widget build(BuildContext context) {
    final lastMessageTime = chat['updatedAt'] != null
        ? (chat['updatedAt'] is DateTime
            ? chat['updatedAt']
            : (chat['updatedAt'] as dynamic).toDate())
        : DateTime.now();

    // Check unread for currentStoreId
    final unreadCount = (chat['unreadCount'] as Map?)?[currentStoreId] ?? 0;

    return InkWell(
      onTap: () {
        // Extract recipient from participants
        final participants = List<String>.from(chat['participants'] ?? []);
        String? recipientId;
        if (participants.isNotEmpty) {
          recipientId = participants.firstWhere(
            (id) => id != currentStoreId,
            orElse: () => '',
          );
          if (recipientId.isEmpty) recipientId = null;
        }

        context.push('/chat/${chat['id']}', extra: {
          'title': chat['displayName'],
          'avatar': chat['displayAvatar'],
          'recipientId': recipientId,
          // Merchant sends as the store, not their personal uid
          'senderIdOverride': currentStoreId,
        });
      },
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 15.h),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(DateFormat.jm('ar_JO').format(lastMessageTime),
                          style: GoogleFonts.cairo(
                              fontSize: 12.sp, color: const Color(0xFF94A3B8))),
                      Text(chat['displayName'] ?? 'عميل',
                          style: GoogleFonts.cairo(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF1E293B))),
                    ],
                  ),
                  SizedBox(height: 4.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (unreadCount > 0)
                        Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 6.w, vertical: 2.h),
                          decoration: BoxDecoration(
                              color: AppColors.primary500,
                              borderRadius: BorderRadius.circular(10.r)),
                          child: Text("$unreadCount",
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.bold)),
                        )
                      else
                        const SizedBox(),
                      Expanded(
                        child: Text(
                          chat['lastMessage'] ?? 'لا توجد رسائل',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                          style: GoogleFonts.cairo(
                              fontSize: 14.sp,
                              color: unreadCount > 0
                                  ? const Color(0xFF1E293B)
                                  : const Color(0xFF64748B),
                              fontWeight: unreadCount > 0
                                  ? FontWeight.bold
                                  : FontWeight.normal),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(width: 8.w),
            IconButton(
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              icon: const HeroIcon(
                HeroIcons.trash,
                size: 20,
                color: AppColors.errorColor,
              ),
              onPressed: () => _showMerchantDeleteChatDialog(
                context,
                chatService,
                chat,
              ),
            ),
            SizedBox(width: 8.w),
            CircleAvatar(
              radius: 25,
              backgroundColor: const Color(0xFFF1F5F9),
              backgroundImage: chat['displayAvatar'] != null
                  ? NetworkImage(chat['displayAvatar'] as String)
                  : null,
              child: chat['displayAvatar'] == null
                  ? const Icon(Icons.person, color: Color(0xFF94A3B8))
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.chat_bubble_outline,
              size: 60, color: Color(0xFFE2E8F0)),
          SizedBox(height: 15.h),
          Text("لا توجد محادثات حالياً",
              style: GoogleFonts.cairo(fontSize: 16.sp, color: Colors.grey)),
        ],
      ),
    );
  }
}
