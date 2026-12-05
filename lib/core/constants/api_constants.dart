class ApiConstants {
  // Default host configuration
  static String host = 'localhost:8080';

  static String get baseUrl => 'http://$host/api';
  static String get wsRawUrl => 'ws://$host/ws-raw';

  // Auth endpoints
  static String get quickJoin => '$baseUrl/auth/quick-join';
  static String get login => '$baseUrl/auth/login';
  static String get register => '$baseUrl/auth/register';
  static String get allUsers => '$baseUrl/auth/users';
  static String usersAndContacts(String userId) => '$baseUrl/auth/users-and-contacts/$userId';

  // Channels endpoints
  static String get channels => '$baseUrl/channels';
  static String channelById(String id) => '$baseUrl/channels/$id';
  static String get moveUser => '$baseUrl/channels/move-user';
  static String get reorderChannels => '$baseUrl/channels/reorder';
  static String deleteChannel(String id) => '$baseUrl/channels/$id';

  // Messages endpoints
  static String get sendMessage => '$baseUrl/messages/send';
  static String channelMessages(String channelId, {int page = 0, int size = 50}) =>
      '$baseUrl/messages/chatroom/$channelId?page=$page&size=$size';
  static String conversationMessages(String user1Id, String user2Id, {int page = 0, int size = 50}) =>
      '$baseUrl/messages/conversation/$user1Id/$user2Id?page=$page&size=$size';
  static String markMessageRead(String messageId) => '$baseUrl/messages/$messageId/read';
  static String unreadCount(String receiverId) => '$baseUrl/messages/unread-count/$receiverId';

  // WebSocket / STOMP destinations
  static String channelTopic(String channelId) => '/topic/channel/$channelId';
  static const String channelEvents = '/topic/channels/events';
  static String channelMembers(String channelId) => '/topic/channel/$channelId/members';
  static const String channelsReordered = '/topic/channels/reordered';
  static const String stompChatSend = '/app/chat.send';
  static String userMovedQueue(String username) => '/user/$username/queue/channel-moved';
}
