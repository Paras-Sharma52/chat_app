import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/channel_model.dart';
import '../models/message_model.dart';
import '../models/user_model.dart';
import '../repositories/message_repository.dart';
import '../repositories/websocket_service.dart';
import 'channel_provider.dart';
import 'di_providers.dart';

class MessagesState {
  final Map<String, List<MessageModel>> messagesByChannel;
  final bool isLoading;
  final bool isSending;
  final String? error;

  const MessagesState({
    this.messagesByChannel = const {},
    this.isLoading = false,
    this.isSending = false,
    this.error,
  });

  List<MessageModel> getChannelMessages(String? channelId) {
    if (channelId == null) return [];
    return messagesByChannel[channelId] ?? [];
  }

  MessagesState copyWith({
    Map<String, List<MessageModel>>? messagesByChannel,
    bool? isLoading,
    bool? isSending,
    String? error,
    bool clearError = false,
  }) {
    return MessagesState(
      messagesByChannel: messagesByChannel ?? this.messagesByChannel,
      isLoading: isLoading ?? this.isLoading,
      isSending: isSending ?? this.isSending,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class MessagesController extends StateNotifier<MessagesState> {
  final MessageRepository _messageRepository;
  final WebSocketService _webSocketService;
  String? _currentSubscribedChannelId;

  MessagesController(this._messageRepository, this._webSocketService)
      : super(const MessagesState());

  void subscribeToChannel(String channelId) {
    if (_currentSubscribedChannelId == channelId) return;

    if (_currentSubscribedChannelId != null) {
      _webSocketService.unsubscribeFromChannelMessages(_currentSubscribedChannelId!);
    }

    _currentSubscribedChannelId = channelId;
    loadMessagesForChannel(channelId);

    _webSocketService.subscribeToChannelMessages(channelId, (incomingMessage) {
      onMessageReceived(incomingMessage);
    });
  }

  Future<void> loadMessagesForChannel(String channelId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final list = await _messageRepository.getChatRoomMessages(channelId);
      final currentMap = Map<String, List<MessageModel>>.from(state.messagesByChannel);
      currentMap[channelId] = list;

      state = state.copyWith(
        messagesByChannel: currentMap,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> sendMessage({
    required String content,
    required String channelId,
    required UserModel sender,
  }) async {
    if (content.trim().isEmpty) return;

    final tempId = 'temp-${DateTime.now().millisecondsSinceEpoch}';
    final localMessage = MessageModel(
      id: tempId,
      senderId: sender.id,
      senderName: sender.fullName.isNotEmpty ? sender.fullName : sender.username,
      content: content.trim(),
      timestamp: DateTime.now(),
      chatRoomId: channelId,
    );

    // 1. Optimistic message update in UI
    _appendMessage(channelId, localMessage);

    // 2. Publish via STOMP WebSocket if connected, and persist via HTTP API
    try {
      _webSocketService.sendChatMessage(localMessage);
    } catch (_) {}

    try {
      final saved = await _messageRepository.sendMessage(localMessage);
      // Replace temporary message with confirmed saved message
      final currentMap = Map<String, List<MessageModel>>.from(state.messagesByChannel);
      final channelList = List<MessageModel>.from(currentMap[channelId] ?? []);
      final index = channelList.indexWhere((m) => m.id == tempId);
      if (index != -1) {
        channelList[index] = saved;
        currentMap[channelId] = channelList;
        state = state.copyWith(messagesByChannel: currentMap);
      }
    } catch (_) {}
  }

  void onMessageReceived(MessageModel message) {
    final channelId = message.chatRoomId;
    if (channelId != null) {
      _appendMessage(channelId, message);
    }
  }

  void _appendMessage(String channelId, MessageModel message) {
    final currentMap = Map<String, List<MessageModel>>.from(state.messagesByChannel);
    final channelList = List<MessageModel>.from(currentMap[channelId] ?? []);

    // Prevent duplicate entries
    final existingIndex = channelList.indexWhere(
      (m) => m.id == message.id || (m.senderId == message.senderId && m.content == message.content && m.timestamp.difference(message.timestamp).inSeconds.abs() < 2),
    );

    if (existingIndex == -1) {
      channelList.add(message);
      channelList.sort((a, b) => a.timestamp.compareTo(b.timestamp));
      currentMap[channelId] = channelList;
      state = state.copyWith(messagesByChannel: currentMap);
    }
  }
}

final messagesProvider =
    StateNotifierProvider<MessagesController, MessagesState>((ref) {
  final repo = ref.watch(messageRepositoryProvider);
  final ws = ref.watch(webSocketServiceProvider);
  final controller = MessagesController(repo, ws);

  // Auto-subscribe whenever active channel changes
  ref.listen<ChannelModel?>(activeChannelProvider, (prev, next) {
    if (next != null) {
      controller.subscribeToChannel(next.id);
    }
  });

  return controller;
});

final currentChannelMessagesProvider = Provider<List<MessageModel>>((ref) {
  final activeChannel = ref.watch(activeChannelProvider);
  final messagesState = ref.watch(messagesProvider);
  return messagesState.getChannelMessages(activeChannel?.id);
});
