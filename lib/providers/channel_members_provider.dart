import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';
import '../repositories/websocket_service.dart';
import 'channel_provider.dart';
import 'di_providers.dart';

class ChannelMembersState {
  final Map<String, List<UserModel>> membersByChannel;
  final List<UserModel> allUsers;
  final bool isLoading;

  const ChannelMembersState({
    this.membersByChannel = const {},
    this.allUsers = const [],
    this.isLoading = false,
  });

  List<UserModel> getMembers(String? channelId) {
    if (channelId == null) return allUsers;
    return membersByChannel[channelId] ?? allUsers;
  }

  ChannelMembersState copyWith({
    Map<String, List<UserModel>>? membersByChannel,
    List<UserModel>? allUsers,
    bool? isLoading,
  }) {
    return ChannelMembersState(
      membersByChannel: membersByChannel ?? this.membersByChannel,
      allUsers: allUsers ?? this.allUsers,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class ChannelMembersController extends StateNotifier<ChannelMembersState> {
  final AuthRepository _authRepository;
  final WebSocketService _webSocketService;
  String? _currentSubscribedChannelId;

  ChannelMembersController(this._authRepository, this._webSocketService)
      : super(const ChannelMembersState()) {
    loadAllUsers();
  }

  Future<void> loadAllUsers() async {
    state = state.copyWith(isLoading: true);
    try {
      final users = await _authRepository.getAllUsers();
      state = state.copyWith(allUsers: users, isLoading: false);
    } catch (_) {
      state = state.copyWith(isLoading: false);
    }
  }

  void subscribeToChannelMembers(String channelId) {
    if (_currentSubscribedChannelId == channelId) return;
    _currentSubscribedChannelId = channelId;

    _webSocketService.subscribeToChannelMembers(channelId, (members) {
      final currentMap = Map<String, List<UserModel>>.from(state.membersByChannel);
      currentMap[channelId] = members;
      state = state.copyWith(membersByChannel: currentMap);
    });
  }

  void onUserMoved(String userId, String? fromChannelId, String toChannelId) {
    // Optimistically update member presence
    final user = state.allUsers.firstWhere(
      (u) => u.id == userId,
      orElse: () => UserModel(id: userId, username: 'User#1001', fullName: 'User', isOnline: true),
    );

    final currentMap = Map<String, List<UserModel>>.from(state.membersByChannel);
    if (fromChannelId != null && currentMap.containsKey(fromChannelId)) {
      currentMap[fromChannelId] = currentMap[fromChannelId]!.where((u) => u.id != userId).toList();
    }

    final toList = List<UserModel>.from(currentMap[toChannelId] ?? []);
    if (!toList.any((u) => u.id == userId)) {
      toList.add(user);
    }
    currentMap[toChannelId] = toList;

    state = state.copyWith(membersByChannel: currentMap);
  }
}

final channelMembersProvider =
    StateNotifierProvider<ChannelMembersController, ChannelMembersState>((ref) {
  final authRepo = ref.watch(authRepositoryProvider);
  final ws = ref.watch(webSocketServiceProvider);
  final controller = ChannelMembersController(authRepo, ws);

  ref.listen(activeChannelProvider, (prev, next) {
    if (next != null) {
      controller.subscribeToChannelMembers(next.id);
    }
  });

  return controller;
});

final activeMembersProvider = Provider<List<UserModel>>((ref) {
  final activeChannel = ref.watch(activeChannelProvider);
  final membersState = ref.watch(channelMembersProvider);
  return membersState.getMembers(activeChannel?.id);
});
