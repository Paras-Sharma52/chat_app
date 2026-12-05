import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../models/message_model.dart';

abstract class MessageRepository {
  Future<MessageModel> sendMessage(MessageModel message);
  Future<List<MessageModel>> getChatRoomMessages(String chatRoomId, {int page = 0, int size = 50});
  Future<bool> markAsRead(String messageId);
  Future<int> getUnreadCount(String receiverId);
}

class MessageRepositoryImpl implements MessageRepository {
  final ApiClient _apiClient;

  MessageRepositoryImpl(this._apiClient);

  List<MessageModel> _defaultSeedMessages(String channelId) {
    final now = DateTime.now();
    return [
      MessageModel(
        id: 'msg-seed-1',
        senderId: 'u3',
        senderName: 'DevBot#0001',
        content: '👋 Welcome to the Discord community chat prototype! You can drag and drop channels or drag members between channels.',
        timestamp: now.subtract(const Duration(minutes: 15)),
        chatRoomId: channelId,
      ),
      MessageModel(
        id: 'msg-seed-2',
        senderId: 'u1',
        senderName: 'Alex#1337',
        content: 'Hey everyone! Testing the Riverpod DI architecture and WebSocket STOMP integration 🚀',
        timestamp: now.subtract(const Duration(minutes: 10)),
        chatRoomId: channelId,
      ),
      MessageModel(
        id: 'msg-seed-3',
        senderId: 'u2',
        senderName: 'Sarah#9021',
        content: 'Real-time drag and drop user moving works seamlessly! Drop someone into a voice lounge to see.',
        timestamp: now.subtract(const Duration(minutes: 2)),
        chatRoomId: channelId,
      ),
    ];
  }

  @override
  Future<MessageModel> sendMessage(MessageModel message) async {
    try {
      final payload = message.toJson();
      final res = await _apiClient.post(ApiConstants.sendMessage, payload);
      if (res is Map<String, dynamic>) {
        if (res.containsKey('data')) {
          return MessageModel.fromJson(res['data'] as Map<String, dynamic>);
        }
        return MessageModel.fromJson(res);
      }
    } catch (_) {}

    // Return the message with timestamp if fallback
    return message;
  }

  @override
  Future<List<MessageModel>> getChatRoomMessages(
    String chatRoomId, {
    int page = 0,
    int size = 50,
  }) async {
    try {
      final res = await _apiClient.get(
        ApiConstants.channelMessages(chatRoomId, page: page, size: size),
      );

      List<dynamic> items = [];
      if (res is Map<String, dynamic> && res.containsKey('content')) {
        // Spring Data Page<T> object
        items = res['content'] as List<dynamic>;
      } else if (res is List) {
        items = res;
      }

      final messages = items.map((m) => MessageModel.fromJson(m as Map<String, dynamic>)).toList();
      // Sort oldest to newest for chat view
      messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
      return messages.isNotEmpty ? messages : _defaultSeedMessages(chatRoomId);
    } catch (_) {
      return _defaultSeedMessages(chatRoomId);
    }
  }

  @override
  Future<bool> markAsRead(String messageId) async {
    try {
      await _apiClient.put(ApiConstants.markMessageRead(messageId), {});
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<int> getUnreadCount(String receiverId) async {
    try {
      final res = await _apiClient.get(ApiConstants.unreadCount(receiverId));
      if (res is Map<String, dynamic> && res.containsKey('unreadCount')) {
        return int.tryParse(res['unreadCount'].toString()) ?? 0;
      }
      return 0;
    } catch (_) {
      return 0;
    }
  }
}
