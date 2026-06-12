import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart' show FormData, MultipartFile;
import 'package:cross_file/cross_file.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../providers/api_providers.dart';
import 'chat_api.dart';

class ChatService {
  final Ref ref;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  ChatService(this.ref);

  ChatApi get _api => ref.read(chatApiProvider);

  // Get conversation list for a user
  Stream<List<Map<String, dynamic>>> getConversations(String userId) {
    return _firestore
        .collection('chats')
        .where('participants', arrayContains: userId)
        .snapshots()
        .asyncMap((snapshot) async {
      final conversations = await Future.wait(snapshot.docs.map((doc) async {
        final data = doc.data();
        final participants = List<String>.from(data['participants'] ?? []);
        final otherId =
            participants.firstWhere((id) => id != userId, orElse: () => '');

        String name = 'مستخدم';
        String? image;

        if (otherId.isNotEmpty) {
          // Try fetching from stores collection first
          final storeDoc =
              await _firestore.collection('stores').doc(otherId).get();
          if (storeDoc.exists) {
            final storeData = storeDoc.data()!;
            name = storeData['name'] ?? 'متجر';
            image = storeData['logoUrl'] ??
                storeData['logo_url'] ??
                storeData['image_url'];
          } else {
            // Fallback to users collection
            final userDoc =
                await _firestore.collection('users').doc(otherId).get();
            if (userDoc.exists) {
              final userData = userDoc.data()!;
              name = userData['name'] ?? 'مستخدم';
              image = userData['photoURL'];
            }
          }
        }

        return {
          'id': doc.id,
          ...data,
          'displayName': name,
          'displayAvatar': image,
          'unread': (data['unreadCount']?[userId] ?? 0) as int,
        };
      }));

      // Sort client-side to avoid composite index requirement
      conversations.sort((a, b) {
        final t1 = a['updatedAt'];
        final t2 = b['updatedAt'];
        if (t1 is Timestamp && t2 is Timestamp) {
          return t2.compareTo(t1);
        }
        return 0;
      });

      return conversations;
    });
  }

  // Get messages for a specific chat
  // Backend writes 'timestamp' (SERVER_TIMESTAMP); legacy docs may have 'createdAt'.
  // We order by 'timestamp' to match the backend schema, and normalise the field
  // client-side so the UI always reads from 'timestamp'.
  Stream<List<Map<String, dynamic>>> getMessages(String chatId) {
    return _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        // Normalise: if 'timestamp' is absent fall back to 'createdAt' so that
        // older (pre-migration) messages still render correctly.
        if (!data.containsKey('timestamp') && data.containsKey('createdAt')) {
          data['timestamp'] = data['createdAt'];
        }
        return {'id': doc.id, ...data};
      }).toList();
    });
  }

  // Send message via Backend API
  Future<void> sendMessage({
    required String chatId,
    required String senderId,
    required String recipientId,
    String? text,
    String? imageUrl,
  }) async {
    final type = imageUrl != null ? 'image' : 'text';

    await _api.sendMessage(
      chatId: chatId,
      senderId: senderId,
      recipientId: recipientId,
      text: text,
      imageUrl: imageUrl,
      type: type,
    );
  }

  // Mark messages as read
  Future<void> markAsRead(String chatId, String userId) async {
    final chatRef = _firestore.collection('chats').doc(chatId);
    await chatRef.update({'unreadCount.$userId': 0});
  }

  // Update typing indicator
  Future<void> setTypingStatus(
      String chatId, String userId, bool isTyping) async {
    await _firestore.collection('chats').doc(chatId).set({
      'typing.$userId': isTyping,
    }, SetOptions(merge: true));
  }

  // Upload image to Cloudinary via backend
  Future<String> uploadChatImage(String chatId, XFile file) async {
    final api = ref.read(apiClientProvider);
    final bytes = await file.readAsBytes();
    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(bytes, filename: file.name),
    });
    final response = await api.post('/reviews/upload-image', data: formData);
    return response.data['url'];
  }

  // Delete chat (via backend — Firestore rules block client deletes).
  // Returns true if deletion was queued in the background (many messages).
  Future<bool> deleteChat(String chatId) async {
    return _api.deleteChat(chatId);
  }
}

final chatServiceProvider = Provider<ChatService>((ref) {
  return ChatService(ref);
});
