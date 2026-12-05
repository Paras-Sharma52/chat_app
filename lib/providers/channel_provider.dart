import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/channel_model.dart';
import '../repositories/channel_repository.dart';
import '../repositories/websocket_service.dart';
import 'di_providers.dart';

List<ChannelModel> get initialDefaultChannels => [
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

class ChannelsState {
  final List<ChannelModel> channels;
  final String? activeChannelId;
  final bool isLoading;
  final String? error;

  const ChannelsState({
    this.channels = const [],
    this.activeChannelId,
    this.isLoading = false,
    this.error,
  });

  ChannelModel? get activeChannel {
    if (activeChannelId == null || channels.isEmpty) {
      return channels.isNotEmpty ? channels.first : null;
    }
    try {
      return channels.firstWhere((c) => c.id == activeChannelId);
    } catch (_) {
      return channels.isNotEmpty ? channels.first : null;
    }
  }

  List<ChannelModel> get textChannels =>
      channels.where((c) => !c.isVoice).toList();

  List<ChannelModel> get voiceChannels =>
      channels.where((c) => c.isVoice).toList();

  ChannelsState copyWith({
    List<ChannelModel>? channels,
    String? activeChannelId,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return ChannelsState(
      channels: channels ?? this.channels,
      activeChannelId: activeChannelId ?? this.activeChannelId,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class ChannelsController extends StateNotifier<ChannelsState> {
  final ChannelRepository _channelRepository;
  final WebSocketService _webSocketService;

  ChannelsController(this._channelRepository, this._webSocketService)
      : super(
          ChannelsState(
            channels: initialDefaultChannels,
            activeChannelId: 'ch-general',
          ),
        ) {
    _init();
  }

  void _init() {
    _setupWebSocketListeners();
    loadChannels();
  }

  void _setupWebSocketListeners() {
    try {
      // Listen for channel events (USER_MOVED, CHANNEL_CREATED, CHANNEL_DELETED)
      _webSocketService.subscribeToChannelEvents((event) {
        if (!mounted) return;
        final type = event['type']?.toString();
        if (type == 'USER_MOVED') {
          final userId = event['userId']?.toString();
          final toChannelId = event['toChannelId']?.toString();
          final fromChannelId = event['fromChannelId']?.toString();
          if (userId != null && toChannelId != null) {
            _applyUserMove(userId, fromChannelId, toChannelId);
          }
        } else if (type == 'CHANNEL_CREATED' && event.containsKey('channel')) {
          final newChannel = ChannelModel.fromJson(event['channel'] as Map<String, dynamic>);
          _applyChannelCreated(newChannel);
        } else if (type == 'CHANNEL_DELETED') {
          final channelId = event['channelId']?.toString();
          if (channelId != null) {
            _applyChannelDeleted(channelId);
          }
        }
      });

      // Listen for drag-and-drop reorder events from other clients
      _webSocketService.subscribeToChannelsReordered((reordered) {
        if (!mounted) return;
        state = state.copyWith(channels: reordered);
      });
    } catch (_) {}
  }

  Future<void> loadChannels() async {
    try {
      final list = await _channelRepository.getChannels();
      if (!mounted) return;

      String? defaultActive = state.activeChannelId;
      if (defaultActive == null && list.isNotEmpty) {
        final firstText = list.firstWhere(
          (c) => !c.isVoice,
          orElse: () => list.first,
        );
        defaultActive = firstText.id;
      }

      state = state.copyWith(
        channels: list,
        activeChannelId: defaultActive,
        isLoading: false,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        error: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  void selectChannel(String channelId) {
    if (state.activeChannelId != channelId) {
      state = state.copyWith(activeChannelId: channelId);
    }
  }

  Future<void> createChannel({required String name, required String type}) async {
    try {
      final created = await _channelRepository.createChannel(
        name: name,
        type: type,
        position: state.channels.length,
      );
      if (!mounted) return;
      _applyChannelCreated(created);
      if (!created.isVoice) {
        selectChannel(created.id);
      }
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> deleteChannel(String channelId) async {
    final prev = state.channels;
    _applyChannelDeleted(channelId);
    final ok = await _channelRepository.deleteChannel(channelId);
    if (!ok && mounted) {
      // Revert if failed
      state = state.copyWith(channels: prev);
    }
  }

  // --- DRAG AND DROP USER BETWEEN CHANNELS ---
  Future<void> moveUser({
    required String userId,
    String? fromChannelId,
    required String toChannelId,
  }) async {
    // 1. Optimistic UI update immediately
    _applyUserMove(userId, fromChannelId, toChannelId);

    // 2. Persist to Backend API
    try {
      await _channelRepository.moveUser(
        userId: userId,
        fromChannelId: fromChannelId,
        toChannelId: toChannelId,
      );
    } catch (_) {
      // Keep optimistic state
    }
  }

  void _applyUserMove(String userId, String? fromChannelId, String toChannelId) {
    final updated = state.channels.map((ch) {
      final currentUsers = List<String>.from(ch.activeUserIds);

      // Remove from old channel or any other channel
      if (ch.id != toChannelId) {
        currentUsers.remove(userId);
      } else {
        // Add to destination channel
        if (!currentUsers.contains(userId)) {
          currentUsers.add(userId);
        }
      }

      return ch.copyWith(activeUserIds: currentUsers);
    }).toList();

    if (mounted) {
      state = state.copyWith(channels: updated);
    }
  }

  // --- DRAG AND DROP CHANNEL REORDERING ---
  Future<void> reorderChannels(int oldIndex, int newIndex) async {
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }

    final list = List<ChannelModel>.from(state.channels);
    final item = list.removeAt(oldIndex);
    list.insert(newIndex, item);

    // Update position indices
    final reorderPayload = <Map<String, dynamic>>[];
    final updatedList = <ChannelModel>[];
    for (int i = 0; i < list.length; i++) {
      final updated = list[i].copyWith(position: i);
      updatedList.add(updated);
      reorderPayload.add({'id': updated.id, 'position': i});
    }

    // 1. Optimistic state update
    if (mounted) {
      state = state.copyWith(channels: updatedList);
    }

    // 2. Call API PUT /api/channels/reorder
    try {
      await _channelRepository.reorderChannels(reorderPayload);
    } catch (_) {}
  }

  void _applyChannelCreated(ChannelModel channel) {
    if (!state.channels.any((c) => c.id == channel.id)) {
      final list = List<ChannelModel>.from(state.channels)..add(channel);
      list.sort((a, b) => a.position.compareTo(b.position));
      if (mounted) {
        state = state.copyWith(channels: list);
      }
    }
  }

  void _applyChannelDeleted(String channelId) {
    final list = state.channels.where((c) => c.id != channelId).toList();
    String? nextActive = state.activeChannelId;
    if (state.activeChannelId == channelId) {
      nextActive = list.isNotEmpty ? list.first.id : null;
    }
    if (mounted) {
      state = state.copyWith(channels: list, activeChannelId: nextActive);
    }
  }
}

final channelsProvider =
    StateNotifierProvider<ChannelsController, ChannelsState>((ref) {
  final repo = ref.watch(channelRepositoryProvider);
  final ws = ref.watch(webSocketServiceProvider);
  return ChannelsController(repo, ws);
});

final activeChannelProvider = Provider<ChannelModel?>((ref) {
  final state = ref.watch(channelsProvider);
  return state.activeChannel;
});
