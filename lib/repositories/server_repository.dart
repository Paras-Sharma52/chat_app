import '../core/network/api_client.dart';
import '../models/server_model.dart';

abstract class ServerRepository {
  Future<List<ServerModel>> getServers();
  Future<ServerModel> addServerByAddress({
    required String name,
    required String hostAddress,
    String? inviteCode,
    String? description,
  });
  Future<ServerModel?> joinByInviteCode(String code);
  Future<bool> checkServerHealth(String hostAddress);
  Future<void> removeServer(String id);
  Future<ServerModel> registerSelfHostedServer({
    required String name,
    required String port,
  });
}

class ServerRepositoryImpl implements ServerRepository {
  final ApiClient _apiClient;

  ServerRepositoryImpl(this._apiClient);

  final List<ServerModel> _servers = [
    const ServerModel(
      id: 'srv-local',
      name: 'My Machine Server',
      hostAddress: 'localhost:8080',
      isOnline: true,
      isSelfHosted: true,
      inviteCode: 'my-pc',
      description: 'Your local Spring Boot node running on this computer.',
    ),
    const ServerModel(
      id: 'srv-remote-1',
      name: "Rohit's Community",
      hostAddress: '103.45.67.89:8080',
      isOnline: true,
      isSelfHosted: false,
      inviteCode: 'rohit-lounge',
      description: 'User-hosted community node hosted across the internet.',
    ),
    const ServerModel(
      id: 'srv-remote-2',
      name: 'Gaming Squad Node',
      hostAddress: 'gaming.chatnode.net:8080',
      isOnline: false,
      isSelfHosted: false,
      inviteCode: 'gaming-squad',
      description: 'Peer-hosted voice and game lounge.',
    ),
  ];

  @override
  Future<List<ServerModel>> getServers() async {
    return List.unmodifiable(_servers);
  }

  @override
  Future<ServerModel> addServerByAddress({
    required String name,
    required String hostAddress,
    String? inviteCode,
    String? description,
  }) async {
    final cleanHost = hostAddress.replaceAll('http://', '').replaceAll('https://', '').replaceAll('/', '');
    final code = inviteCode ?? 'code-${DateTime.now().millisecondsSinceEpoch % 10000}';

    final isOnline = await checkServerHealth(cleanHost);

    final server = ServerModel(
      id: 'srv-${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim().isEmpty ? 'Server ($cleanHost)' : name.trim(),
      hostAddress: cleanHost,
      isOnline: isOnline,
      isSelfHosted: cleanHost.startsWith('localhost') || cleanHost.startsWith('127.0.0.1'),
      inviteCode: code,
      description: description ?? 'Decentralized peer node at $cleanHost',
    );

    _servers.add(server);
    return server;
  }

  @override
  Future<ServerModel?> joinByInviteCode(String code) async {
    final cleanCode = code.trim().toLowerCase();

    // Check if known in our directory or resolve code
    try {
      final existing = _servers.firstWhere(
        (s) => s.inviteCode.toLowerCase() == cleanCode || s.id.toLowerCase() == cleanCode,
      );
      return existing;
    } catch (_) {
      // If code format looks like an address e.g. "123.45.67.89:8080" or domain
      if (cleanCode.contains('.') || cleanCode.contains(':')) {
        return await addServerByAddress(
          name: 'Joined via Code',
          hostAddress: cleanCode,
          inviteCode: cleanCode,
        );
      }
      return null;
    }
  }

  @override
  Future<bool> checkServerHealth(String hostAddress) async {
    final clean = hostAddress.replaceAll('http://', '').replaceAll('https://', '').replaceAll('/', '');
    final testUrl = 'http://$clean/api/channels';
    return await _apiClient.checkHealth(testUrl);
  }

  @override
  Future<void> removeServer(String id) async {
    _servers.removeWhere((s) => s.id == id);
  }

  @override
  Future<ServerModel> registerSelfHostedServer({
    required String name,
    required String port,
  }) async {
    final host = 'localhost:$port';
    final server = ServerModel(
      id: 'srv-local-${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      hostAddress: host,
      isOnline: true,
      isSelfHosted: true,
      inviteCode: 'host-${name.toLowerCase().replaceAll(' ', '-')}',
      description: 'Your self-hosted community server',
    );
    _servers.insert(0, server);
    return server;
  }
}
