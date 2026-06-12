// lib/core/services/chat_api.dart
// Chat API Service - Interact with backend chat endpoints

import 'package:dio/dio.dart';
import '../exceptions/api_exception.dart';
import 'api_client.dart';

class ChatApi {
  final ApiClient _client;

  ChatApi(this._client);

  // ═══════════════════════════════════════════════════════════════════
  // CHAT OPERATIONS
  // ═══════════════════════════════════════════════════════════════════

  /// Get or create chat between current user and another user/store
  Future<Map<String, dynamic>> getOrCreateChat(String recipientId) async {
    try {
      final response = await _client.get(
        '/api/chats/between',
        queryParameters: {'user2_id': recipientId},
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ في فتح المحادثة',
      );
    }
  }

  /// Get all user chats
  Future<List<Map<String, dynamic>>> getChats() async {
    try {
      final response = await _client.get('/api/chats');
      final data = response.data;
      if (data is List) {
        return List<Map<String, dynamic>>.from(data);
      }
      return [];
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ في تحميل المحادثات',
      );
    }
  }

  /// Start or resume a chat linked to an order
  Future<Map<String, dynamic>> startChatWithOrder({
    required String user2Id,
    required String orderId,
  }) async {
    try {
      final response = await _client.post(
        '/api/chats/start-with-order',
        queryParameters: {'user2_id': user2Id, 'order_id': orderId},
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
          message: e.toString(), arabicMessage: 'حدث خطأ في بدء المحادثة');
    }
  }

  /// Get order linked to a chat
  Future<Map<String, dynamic>> getChatOrder(String chatId) async {
    try {
      final response = await _client.get('/api/chats/$chatId/order');
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
          message: e.toString(), arabicMessage: 'حدث خطأ في تحميل الطلب');
    }
  }

  /// Send message
  Future<Map<String, dynamic>> sendMessage({
    required String chatId,
    required String senderId,
    required String recipientId,
    String? text,
    String type = 'text',
    Map<String, dynamic>? productData,
    String? imageUrl,
  }) async {
    try {
      final response = await _client.post(
        '/api/chats/$chatId/messages',
        data: {
          'sender_id': senderId,
          'receiver_id': recipientId,
          'text': text ?? '',
          'type': type,
          if (productData != null) 'product_data': productData,
          if (imageUrl != null) 'image_url': imageUrl,
        },
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ في إرسال الرسالة',
      );
    }
  }

  /// Delete chat and all messages (server-side / Admin SDK).
  /// Returns [true] if the server queued a large delete (HTTP 202); [false] if completed synchronously.
  Future<bool> deleteChat(String chatId) async {
    try {
      final response = await _client.delete('/api/chats/$chatId');
      if (response.statusCode == 202) return true;
      final data = response.data;
      if (data is Map && data['processing'] == true) return true;
      return false;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(
        message: e.toString(),
        arabicMessage: 'حدث خطأ في حذف المحادثة',
      );
    }
  }
}
