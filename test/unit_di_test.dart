import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:chat_app/core/network/api_client.dart';
import 'package:chat_app/providers/di_providers.dart';
import 'package:chat_app/providers/channel_provider.dart';
import 'package:chat_app/providers/auth_provider.dart';
import 'package:chat_app/providers/server_provider.dart';
import 'package:chat_app/models/channel_model.dart';
import 'package:chat_app/models/message_model.dart';
import 'package:chat_app/repositories/channel_repository.dart';

// In-Memory Mock Channel Repository for DI testing
class MockChannelRepository implements ChannelRepository {
  final List<ChannelModel> _channels = [
    ChannelModel(id: 'ch-1', name: 'general', type: 'TEXT', position: 0),
    ChannelModel(id: 'ch-2', name: 'gaming-voice', type: 'VOICE', position: 1),
  ];

  @override
  Future<List<ChannelModel>> getChannels() async => List.from(_channels);

  @override
  Future<ChannelModel?> getChannelById(String id) async =>
      _channels.firstWhere((c) => c.id == id);

  @override
  Future<ChannelModel> createChannel({required String name, required String type, int? position}) async {
    final ch = ChannelModel(id: 'ch-${_channels.length + 1}', name: name, type: type, position: position ?? _channels.length);
    _channels.add(ch);
    return ch;
  }

  @override
  Future<bool> deleteChannel(String id) async {
    _channels.removeWhere((c) => c.id == id);
    return true;
  }

  @override
  Future<Map<String, dynamic>> moveUser({required String userId, String? fromChannelId, required String toChannelId}) async {
    return {'userId': userId, 'toChannelId': toChannelId};
  }

  @override
  Future<List<ChannelModel>> reorderChannels(List<Map<String, dynamic>> reorderList) async {
    return _channels;
  }
}

void main() {
  group('Dependency Injection & Riverpod Tests', () {
    test('DI Container resolves ApiClient and Repositories', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final apiClient = container.read(apiClientProvider);
      final authRepo = container.read(authRepositoryProvider);
      final channelRepo = container.read(channelRepositoryProvider);
      final messageRepo = container.read(messageRepositoryProvider);
      final wsService = container.read(webSocketServiceProvider);

      expect(apiClient, isA<ApiClient>());
      expect(authRepo, isNotNull);
      expect(channelRepo, isNotNull);
      expect(messageRepo, isNotNull);
      expect(wsService, isNotNull);
    });

    test('DI Architecture allows overriding ChannelRepository with Mock', () async {
      final mockRepo = MockChannelRepository();
      final container = ProviderContainer(
        overrides: [
          channelRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(container.dispose);

      final channelNotifier = container.read(channelsProvider.notifier);
      await channelNotifier.loadChannels();

      final state = container.read(channelsProvider);
      expect(state.channels.length, 2);
      expect(state.channels.first.name, 'general');

      // Test drag and drop move user with mock
      await channelNotifier.moveUser(
        userId: 'test-user-123',
        fromChannelId: 'ch-1',
        toChannelId: 'ch-2',
      );

      final updated = container.read(channelsProvider);
      final target = updated.channels.firstWhere((c) => c.id == 'ch-2');
      expect(target.activeUserIds.contains('test-user-123'), isTrue);

      // Test create channel via DI
      await channelNotifier.createChannel(name: 'random-fun', type: 'TEXT');
      final stateAfterCreate = container.read(channelsProvider);
      expect(stateAfterCreate.channels.any((c) => c.name == 'random-fun'), isTrue);
    });

    test('Auth quick-join fallback and models test', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final authNotifier = container.read(authProvider.notifier);
      final success = await authNotifier.quickJoin('Rohit');

      expect(success, isTrue);
      final authState = container.read(authProvider);
      expect(authState.user, isNotNull);
      expect(authState.user!.cleanName, 'Rohit');
      expect(authState.user!.discriminator.startsWith('#'), isTrue);
      expect(authState.token, isNotNull);
    });

    test('ServersController switches host address and adds servers dynamically', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final serversNotifier = container.read(serversProvider.notifier);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final initialState = container.read(serversProvider);
      expect(initialState.servers.isNotEmpty, isTrue);

      // Add a peer server by IP
      final added = await serversNotifier.addServer(
        name: "Rohit's Rig",
        hostAddress: '103.45.67.89:8080',
        autoSwitch: true,
      );

      expect(added, isNotNull);
      final active = container.read(activeServerProvider);
      expect(active?.name, "Rohit's Rig");
      expect(active?.hostAddress, '103.45.67.89:8080');

      // Verify global server configuration was updated
      final config = container.read(serverConfigProvider);
      expect(config.host, '103.45.67.89:8080');
    });

    test('Message model serializes and formats dates correctly', () {
      final now = DateTime.now();
      final msg = MessageModel(
        id: 'm1',
        senderId: 'u1',
        senderName: 'Alex#1337',
        content: 'Hello STOMP',
        timestamp: now,
        chatRoomId: 'ch-general',
      );

      final json = msg.toJson();
      expect(json['content'], 'Hello STOMP');
      expect(json['senderId'], 'u1');
      expect(msg.formattedTime, isNotEmpty);
      expect(msg.formattedDate.contains('Today'), isTrue);
    });
  });
}
