import 'package:intl/intl.dart';

class MessageModel {
  final String id;
  final String senderId;
  final String senderName;
  final String? receiverId;
  final String content;
  final String type; // TEXT, IMAGE, FILE, etc.
  final DateTime timestamp;
  final bool isRead;
  final String? chatRoomId;

  MessageModel({
    required this.id,
    required this.senderId,
    String? senderName,
    this.receiverId,
    required this.content,
    this.type = 'TEXT',
    DateTime? timestamp,
    this.isRead = false,
    this.chatRoomId,
  })  : senderName = senderName ?? (senderId.isNotEmpty ? senderId : 'Anonymous'),
        timestamp = timestamp ?? DateTime.now();

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    DateTime parseTime(dynamic raw) {
      if (raw == null) return DateTime.now();
      if (raw is String) return DateTime.tryParse(raw) ?? DateTime.now();
      if (raw is int) return DateTime.fromMillisecondsSinceEpoch(raw);
      return DateTime.now();
    }

    final sId = json['senderId']?.toString() ?? 'user';
    final sName = json['senderName']?.toString() ?? json['username']?.toString() ?? sId;

    return MessageModel(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      senderId: sId,
      senderName: sName,
      receiverId: json['receiverId']?.toString(),
      content: json['content']?.toString() ?? '',
      type: json['type']?.toString() ?? 'TEXT',
      timestamp: parseTime(json['timestamp']),
      isRead: json['isRead'] == true || json['read'] == true,
      chatRoomId: json['chatRoomId']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id.isNotEmpty) 'id': id,
      'senderId': senderId,
      'senderName': senderName,
      if (receiverId != null) 'receiverId': receiverId,
      'content': content,
      'type': type,
      'timestamp': timestamp.toIso8601String(),
      'isRead': isRead,
      if (chatRoomId != null) 'chatRoomId': chatRoomId,
    };
  }

  String get formattedTime {
    return DateFormat('hh:mm a').format(timestamp);
  }

  String get formattedDate {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final msgDate = DateTime(timestamp.year, timestamp.month, timestamp.day);

    if (msgDate == today) {
      return 'Today at $formattedTime';
    } else if (msgDate == today.subtract(const Duration(days: 1))) {
      return 'Yesterday at $formattedTime';
    } else {
      return DateFormat('MM/dd/yyyy hh:mm a').format(timestamp);
    }
  }

  MessageModel copyWith({
    String? id,
    String? senderId,
    String? senderName,
    String? receiverId,
    String? content,
    String? type,
    DateTime? timestamp,
    bool? isRead,
    String? chatRoomId,
  }) {
    return MessageModel(
      id: id ?? this.id,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      receiverId: receiverId ?? this.receiverId,
      content: content ?? this.content,
      type: type ?? this.type,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
      chatRoomId: chatRoomId ?? this.chatRoomId,
    );
  }
}
