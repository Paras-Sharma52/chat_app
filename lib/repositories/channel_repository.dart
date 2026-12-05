import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../models/channel_model.dart';

abstract class ChannelRepository {
  Future<List<ChannelModel>> getChannels();
  Future<ChannelModel?> getChannelById(String channelId);
  Future<ChannelModel> createChannel({
    required String name,
    required String type,
    int? position,
  });
  Future<bool> deleteChannel(String channelId);
  Future<Map<String, dynamic>> moveUser({
    required String userId,
    String? fromChannelId,
    required String toChannelId,
  });
  Future<List<ChannelModel>> reorderChannels(List<Map<String, dynamic>> reorderList);
}

class ChannelRepositoryImpl implements ChannelRepository {
  final ApiClient _apiClient;

  ChannelRepositoryImpl(this._apiClient);

  List<ChannelModel> _defaultChannels() => [
        ChannelModel(
          id: 'ch-general',
          name: 'general',
          type: 'TEXT',
          position: 0,
          description: 'General community discussion and hangouts',
          activeUserIds: ['u1', 'u2'],
        ),
        ChannelModel(
          id: 'ch-announcements',
          name: 'announcements',
          type: 'TEXT',
          position: 1,
          description: 'Official announcements and server updates',
          activeUserIds: ['u3'],
        ),
        ChannelModel(
          id: 'ch-random',
          name: 'random',
          type: 'TEXT',
          position: 2,
          description: 'Memes, off-topic chat, and fun stuff',
          activeUserIds: [],
        ),
        ChannelModel(
          id: 'ch-voice-general',
          name: 'General Voice',
          type: 'VOICE',
          position: 3,
          description: 'Open voice lounge for everyone',
          activeUserIds: ['u1'],
        ),
        ChannelModel(
          id: 'ch-voice-gaming',
          name: 'Gaming Lounge',
          type: 'VOICE',
          position: 4,
          description: 'Gaming squads voice chat',
          activeUserIds: ['u2'],
        ),
      ];

  @override
  Future<List<ChannelModel>> getChannels() async {
    try {
      final res = await _apiClient.get(ApiConstants.channels);
      if (res is List) {
        final list = res.map((c) => ChannelModel.fromJson(c)).toList();
        list.sort((a, b) => a.position.compareTo(b.position));
        return list.isNotEmpty ? list : _defaultChannels();
      }
      return _defaultChannels();
    } catch (_) {
      return _defaultChannels();
    }
  }

  @override
  Future<ChannelModel?> getChannelById(String channelId) async {
    try {
      final res = await _apiClient.get(ApiConstants.channelById(channelId));
      if (res is Map<String, dynamic>) {
        return ChannelModel.fromJson(res);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<ChannelModel> createChannel({
    required String name,
    required String type,
    int? position,
  }) async {
    final payload = {
      'name': name.toLowerCase().replaceAll(' ', '-'),
      'type': type.toUpperCase(),
      'position': position ?? 0,
    };

    try {
      final res = await _apiClient.post(ApiConstants.channels, payload);
      if (res is Map<String, dynamic>) {
        return ChannelModel.fromJson(res);
      }
    } catch (_) {}

    return ChannelModel(
      id: 'ch-${DateTime.now().millisecondsSinceEpoch}',
      name: payload['name'] as String,
      type: payload['type'] as String,
      position: payload['position'] as int,
    );
  }

  @override
  Future<bool> deleteChannel(String channelId) async {
    try {
      await _apiClient.delete(ApiConstants.deleteChannel(channelId));
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<Map<String, dynamic>> moveUser({
    required String userId,
    String? fromChannelId,
    required String toChannelId,
  }) async {
    final payload = {
      'userId': userId,
      if (fromChannelId != null) 'fromChannelId': fromChannelId,
      'toChannelId': toChannelId,
    };

    try {
      final res = await _apiClient.post(ApiConstants.moveUser, payload);
      if (res is Map<String, dynamic>) {
        return res;
      }
    } catch (_) {}

    return {
      'type': 'USER_MOVED',
      'userId': userId,
      'fromChannelId': fromChannelId,
      'toChannelId': toChannelId,
    };
  }

  @override
  Future<List<ChannelModel>> reorderChannels(
    List<Map<String, dynamic>> reorderList,
  ) async {
    try {
      final res = await _apiClient.put(ApiConstants.reorderChannels, reorderList);
      if (res is List) {
        final list = res.map((c) => ChannelModel.fromJson(c)).toList();
        list.sort((a, b) => a.position.compareTo(b.position));
        return list;
      }
    } catch (_) {}

    return [];
  }
}
