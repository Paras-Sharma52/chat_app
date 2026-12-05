import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/server_model.dart';
import '../repositories/server_repository.dart';
import 'channel_provider.dart';
import 'di_providers.dart';

class ServersState {
  final List<ServerModel> servers;
  final String activeServerId;
  final bool isCheckingHealth;

  const ServersState({
    this.servers = const [],
    this.activeServerId = 'srv-local',
    this.isCheckingHealth = false,
  });

  ServerModel? get activeServer {
    try {
      return servers.firstWhere((s) => s.id == activeServerId);
    } catch (_) {
      return servers.isNotEmpty ? servers.first : null;
    }
  }

  ServersState copyWith({
    List<ServerModel>? servers,
    String? activeServerId,
    bool? isCheckingHealth,
  }) {
    return ServersState(
      servers: servers ?? this.servers,
      activeServerId: activeServerId ?? this.activeServerId,
      isCheckingHealth: isCheckingHealth ?? this.isCheckingHealth,
    );
  }
}

class ServersController extends StateNotifier<ServersState> {
  final ServerRepository _serverRepository;
  final Ref _ref;

  ServersController(this._serverRepository, this._ref)
      : super(const ServersState()) {
    _init();
  }

  Future<void> _init() async {
    final list = await _serverRepository.getServers();
    if (!mounted) return;

    state = state.copyWith(
      servers: list,
      activeServerId: list.isNotEmpty ? list.first.id : 'srv-local',
    );

    // Initial health check
    checkAllHealth();
  }

  Future<void> switchServer(String serverId) async {
    if (state.activeServerId == serverId) return;

    final target = state.servers.firstWhere(
      (s) => s.id == serverId,
      orElse: () => state.servers.first,
    );

    state = state.copyWith(activeServerId: target.id);

    // 1. Update global host configuration
    await _ref.read(serverConfigProvider.notifier).updateHost(target.hostAddress);

    // 2. Reload channels from the new server host
    _ref.read(channelsProvider.notifier).loadChannels();
  }

  Future<ServerModel?> addServer({
    required String name,
    required String hostAddress,
    String? inviteCode,
    String? description,
    bool autoSwitch = true,
  }) async {
    try {
      final newServer = await _serverRepository.addServerByAddress(
        name: name,
        hostAddress: hostAddress,
        inviteCode: inviteCode,
        description: description,
      );

      final updated = List<ServerModel>.from(state.servers)..add(newServer);
      if (mounted) {
        state = state.copyWith(servers: updated);
      }

      if (autoSwitch) {
        await switchServer(newServer.id);
      }
      return newServer;
    } catch (_) {
      return null;
    }
  }

  Future<ServerModel?> joinByInviteCode(String code) async {
    final resolved = await _serverRepository.joinByInviteCode(code);
    if (resolved != null) {
      if (!state.servers.any((s) => s.id == resolved.id)) {
        final updated = List<ServerModel>.from(state.servers)..add(resolved);
        if (mounted) {
          state = state.copyWith(servers: updated);
        }
      }
      await switchServer(resolved.id);
      return resolved;
    }
    return null;
  }

  Future<void> checkAllHealth() async {
    if (!mounted) return;
    state = state.copyWith(isCheckingHealth: true);

    final updated = <ServerModel>[];
    for (final s in state.servers) {
      final isOnline = await _serverRepository.checkServerHealth(s.hostAddress);
      updated.add(s.copyWith(isOnline: isOnline));
    }

    if (mounted) {
      final healthMap = {for (var s in updated) s.id: s.isOnline};
      final merged = state.servers.map((s) {
        if (healthMap.containsKey(s.id)) {
          return s.copyWith(isOnline: healthMap[s.id]!);
        }
        return s;
      }).toList();

      state = state.copyWith(
        servers: merged,
        isCheckingHealth: false,
      );
    }
  }

  Future<void> removeServer(String id) async {
    await _serverRepository.removeServer(id);
    final updated = state.servers.where((s) => s.id != id).toList();
    String nextActive = state.activeServerId;
    if (state.activeServerId == id) {
      nextActive = updated.isNotEmpty ? updated.first.id : 'srv-local';
    }

    if (mounted) {
      state = state.copyWith(servers: updated, activeServerId: nextActive);
    }

    if (state.activeServer != null) {
      await switchServer(state.activeServer!.id);
    }
  }

  Future<void> registerSelfHost({required String name, String port = '8080'}) async {
    final server = await _serverRepository.registerSelfHostedServer(name: name, port: port);
    final updated = List<ServerModel>.from(state.servers)..insert(0, server);
    if (mounted) {
      state = state.copyWith(servers: updated);
    }
    await switchServer(server.id);
  }
}

final serversProvider = StateNotifierProvider<ServersController, ServersState>((ref) {
  final repo = ref.watch(serverRepositoryProvider);
  return ServersController(repo, ref);
});

final activeServerProvider = Provider<ServerModel?>((ref) {
  final state = ref.watch(serversProvider);
  return state.activeServer;
});
