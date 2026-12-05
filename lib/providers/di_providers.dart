import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../core/network/stomp_client.dart';
import '../repositories/auth_repository.dart';
import '../repositories/channel_repository.dart';
import '../repositories/message_repository.dart';
import '../repositories/server_repository.dart';
import '../repositories/websocket_service.dart';

// --- CORE SINGLETON PROVIDERS ---

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient();
});

final stompClientProvider = Provider<StompClient>((ref) {
  final client = StompClient();
  ref.onDispose(() {
    client.dispose();
  });
  return client;
});

// --- REPOSITORY INJECTIONS (IoC / Dependency Inversion) ---

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return AuthRepositoryImpl(client);
});

final channelRepositoryProvider = Provider<ChannelRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return ChannelRepositoryImpl(client);
});

final messageRepositoryProvider = Provider<MessageRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return MessageRepositoryImpl(client);
});

final serverRepositoryProvider = Provider<ServerRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return ServerRepositoryImpl(client);
});

final webSocketServiceProvider = Provider<WebSocketService>((ref) {
  final stomp = ref.watch(stompClientProvider);
  final ws = WebSocketServiceImpl(stomp);
  ref.onDispose(() {
    ws.disconnect();
  });
  return ws;
});

// --- SERVER CONFIG & STATUS PROVIDERS ---

class ServerConfig {
  final String host;
  final bool isBackendOnline;
  final bool demoMode;

  const ServerConfig({
    required this.host,
    this.isBackendOnline = false,
    this.demoMode = false,
  });

  ServerConfig copyWith({
    String? host,
    bool? isBackendOnline,
    bool? demoMode,
  }) {
    return ServerConfig(
      host: host ?? this.host,
      isBackendOnline: isBackendOnline ?? this.isBackendOnline,
      demoMode: demoMode ?? this.demoMode,
    );
  }
}

class ServerConfigNotifier extends StateNotifier<ServerConfig> {
  final ApiClient _apiClient;
  final WebSocketService _wsService;

  ServerConfigNotifier(this._apiClient, this._wsService)
      : super(ServerConfig(host: ApiConstants.host)) {
    checkConnection();
  }

  Future<void> updateHost(String newHost) async {
    ApiConstants.host = newHost;
    state = state.copyWith(host: newHost);
    _wsService.disconnect();
    _wsService.connect(customWsUrl: ApiConstants.wsRawUrl);
    await checkConnection();
  }

  Future<bool> checkConnection() async {
    final ok = await _apiClient.checkHealth(ApiConstants.channels);
    state = state.copyWith(isBackendOnline: ok);
    return ok;
  }

  void toggleDemoMode() {
    state = state.copyWith(demoMode: !state.demoMode);
  }
}

final serverConfigProvider =
    StateNotifierProvider<ServerConfigNotifier, ServerConfig>((ref) {
  final api = ref.watch(apiClientProvider);
  final ws = ref.watch(webSocketServiceProvider);
  return ServerConfigNotifier(api, ws);
});

final stompStatusProvider = StreamProvider<StompStatus>((ref) {
  final ws = ref.watch(webSocketServiceProvider);
  return ws.statusStream;
});
