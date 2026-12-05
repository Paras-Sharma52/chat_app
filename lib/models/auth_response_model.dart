import 'channel_model.dart';
import 'user_model.dart';

class AuthResponseModel {
  final String message;
  final String uid;
  final String username;
  final String fullName;
  final String token;
  final String? channelId;
  final String? channelName;
  final List<ChannelModel> channels;

  AuthResponseModel({
    required this.message,
    required this.uid,
    required this.username,
    required this.fullName,
    required this.token,
    this.channelId,
    this.channelName,
    List<ChannelModel>? channels,
  }) : channels = channels ?? [];

  factory AuthResponseModel.fromJson(Map<String, dynamic> json) {
    List<ChannelModel> channelList = [];
    if (json['channels'] is List) {
      channelList = (json['channels'] as List)
          .map((c) => ChannelModel.fromJson(c as Map<String, dynamic>))
          .toList();
    }

    final uid = json['uid']?.toString() ?? json['id']?.toString() ?? '';
    final username = json['username']?.toString() ?? '';
    final fullName = json['fullName']?.toString() ?? json['name']?.toString() ?? username;

    return AuthResponseModel(
      message: json['message']?.toString() ?? 'Success',
      uid: uid,
      username: username,
      fullName: fullName,
      token: json['token']?.toString() ?? '',
      channelId: json['channelId']?.toString(),
      channelName: json['channelName']?.toString(),
      channels: channelList,
    );
  }

  UserModel toUserModel() {
    return UserModel(
      id: uid,
      username: username,
      fullName: fullName,
      currentToken: token,
      isOnline: true,
    );
  }
}
