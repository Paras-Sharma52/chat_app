import '../core/constants/api_constants.dart';
import '../core/network/stomp_client.dart';
import '../models/channel_model.dart';
import '../models/message_model.dart';
import '../models/user_model.dart';

abstract class WebSocketService {
  void connect({String? customWsUrl});
  void disconnect();
  Stream<StompStatus> get statusStream;
  StompStatus get currentStatus;
  bool get isConnected;

  void subscribeToChannelMessages(String channelId, void Function(MessageModel message) onMessage);
  void unsubscribeFromChannelMessages(String channelId);

  void subscribeToChannelEvents(void Function(Map<String, dynamic> event) onEvent);
  void subscribeToChannelsReordered(void Function(List<ChannelModel> reordered) onReordered);
  void subscribeToChannelMembers(String channelId, void Function(List<UserModel> members) onMembers);
  void subscribeToUserMovedQueue(String username, void Function(Map<String, dynamic> event) onEvent);

  void sendChatMessage(MessageModel message);
}

class WebSocketServiceImpl implements WebSocketService {
  final StompClient _stompClient;
  final Map<String, MessageCallback> _callbacks = {};

  WebSocketServiceImpl(this._stompClient);

  @override
  void connect({String? customWsUrl}) {
    final url = customWsUrl ?? ApiConstants.wsRawUrl;
    _stompClient.connect(url);
  }

  @override
  void disconnect() {
    _stompClient.disconnect();
    _callbacks.clear();
  }

  @override
  Stream<StompStatus> get statusStream => _stompClient.statusStream;

  @override
  StompStatus get currentStatus => _stompClient.status;

  @override
  bool get isConnected => _stompClient.isConnected;

  @override
  void subscribeToChannelMessages(
    String channelId,
    void Function(MessageModel message) onMessage,
  ) {
    final destination = ApiConstants.channelTopic(channelId);
    void callback(Map<String, dynamic> jsonPayload, String raw) {
      if (jsonPayload.isNotEmpty) {
        final msg = MessageModel.fromJson(jsonPayload);
        onMessage(msg);
      }
    }

    _callbacks[destination] = callback;
    _stompClient.subscribe(destination, callback);
  }

  @override
  void unsubscribeFromChannelMessages(String channelId) {
    final destination = ApiConstants.channelTopic(channelId);
    final cb = _callbacks.remove(destination);
    if (cb != null) {
      _stompClient.unsubscribe(destination, cb);
    }
  }

  @override
  void subscribeToChannelEvents(void Function(Map<String, dynamic> event) onEvent) {
    const destination = ApiConstants.channelEvents;
    void callback(Map<String, dynamic> jsonPayload, String raw) {
      onEvent(jsonPayload);
    }

    _callbacks[destination] = callback;
    _stompClient.subscribe(destination, callback);
  }

  @override
  void subscribeToChannelsReordered(
    void Function(List<ChannelModel> reordered) onReordered,
  ) {
    const destination = ApiConstants.channelsReordered;
    void callback(Map<String, dynamic> jsonPayload, String raw) {
      if (jsonPayload.containsKey('list') && jsonPayload['list'] is List) {
        final list = (jsonPayload['list'] as List)
            .map((e) => ChannelModel.fromJson(e as Map<String, dynamic>))
            .toList();
        onReordered(list);
      }
    }

    _callbacks[destination] = callback;
    _stompClient.subscribe(destination, callback);
  }

  @override
  void subscribeToChannelMembers(
    String channelId,
    void Function(List<UserModel> members) onMembers,
  ) {
    final destination = ApiConstants.channelMembers(channelId);
    void callback(Map<String, dynamic> jsonPayload, String raw) {
      if (jsonPayload.containsKey('list') && jsonPayload['list'] is List) {
        final list = (jsonPayload['list'] as List)
            .map((e) => UserModel.fromJson(e as Map<String, dynamic>))
            .toList();
        onMembers(list);
      }
    }

    _callbacks[destination] = callback;
    _stompClient.subscribe(destination, callback);
  }

  @override
  void subscribeToUserMovedQueue(
    String username,
    void Function(Map<String, dynamic> event) onEvent,
  ) {
    final destination = ApiConstants.userMovedQueue(username);
    void callback(Map<String, dynamic> jsonPayload, String raw) {
      onEvent(jsonPayload);
    }

    _callbacks[destination] = callback;
    _stompClient.subscribe(destination, callback);
  }

  @override
  void sendChatMessage(MessageModel message) {
    _stompClient.send(ApiConstants.stompChatSend, message.toJson());
  }
}
