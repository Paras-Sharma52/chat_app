import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/discord_theme.dart';
import '../../providers/server_provider.dart';

class JoinOrHostServerDialog extends ConsumerStatefulWidget {
  const JoinOrHostServerDialog({super.key});

  @override
  ConsumerState<JoinOrHostServerDialog> createState() => _JoinOrHostServerDialogState();
}

class _JoinOrHostServerDialogState extends ConsumerState<JoinOrHostServerDialog>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Tab 1: Join by Address
  final _serverNameController = TextEditingController();
  final _hostAddressController = TextEditingController();
  bool _isConnecting = false;
  String? _addressError;

  // Tab 2: Join by Invite Code
  final _inviteCodeController = TextEditingController();
  String? _inviteError;

  // Tab 3: Host Local Server
  final _hostNodeNameController = TextEditingController(text: "My Machine Server");
  final _hostPortController = TextEditingController(text: "8080");

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _serverNameController.dispose();
    _hostAddressController.dispose();
    _inviteCodeController.dispose();
    _hostNodeNameController.dispose();
    _hostPortController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: DiscordColors.cardBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 480,
        constraints: const BoxConstraints(maxHeight: 560),
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: DiscordColors.blurple,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.dns_rounded, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Add or Host a Server',
                    style: TextStyle(
                      color: DiscordColors.textHeader,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: DiscordColors.textMuted),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Tab Bar
            TabBar(
              controller: _tabController,
              indicatorColor: DiscordColors.blurple,
              labelColor: DiscordColors.textHeader,
              unselectedLabelColor: DiscordColors.textMuted,
              tabs: const [
                Tab(text: 'Join by IP'),
                Tab(text: 'Invite Code'),
                Tab(text: 'Host Node'),
              ],
            ),

            const SizedBox(height: 16),

            // Tab View
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildJoinByAddressTab(),
                  _buildJoinByCodeTab(),
                  _buildHostServerTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildJoinByAddressTab() {
    return ListView(
      children: [
        const Text(
          'Connect to a friend\'s machine or cloud node directly via IP / Domain.',
          style: TextStyle(color: DiscordColors.textMuted, fontSize: 12),
        ),
        const SizedBox(height: 14),
        const Text(
          'SERVER NICKNAME',
          style: TextStyle(color: DiscordColors.textMuted, fontSize: 11, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _serverNameController,
          style: const TextStyle(color: DiscordColors.textHeader),
          decoration: InputDecoration(
            filled: true,
            fillColor: DiscordColors.chatInput,
            hintText: "e.g. Rohit's Community Node",
            hintStyle: const TextStyle(color: DiscordColors.textMuted),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'SERVER ADDRESS (IP:PORT OR TUNNEL DOMAIN)',
          style: TextStyle(color: DiscordColors.textMuted, fontSize: 11, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _hostAddressController,
          style: const TextStyle(color: DiscordColors.textHeader),
          decoration: InputDecoration(
            filled: true,
            fillColor: DiscordColors.chatInput,
            hintText: 'e.g. 103.45.67.89:8080 or rohit.trycloudflare.com',
            hintStyle: const TextStyle(color: DiscordColors.textMuted),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide.none),
          ),
        ),
        if (_addressError != null) ...[
          const SizedBox(height: 8),
          Text(_addressError!, style: const TextStyle(color: DiscordColors.red, fontSize: 12)),
        ],
        const SizedBox(height: 16),
        SizedBox(
          height: 42,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: DiscordColors.blurple,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
            onPressed: _isConnecting
                ? null
                : () async {
                    final host = _hostAddressController.text.trim();
                    final name = _serverNameController.text.trim();
                    if (host.isEmpty) {
                      setState(() => _addressError = 'Host address is required');
                      return;
                    }
                    setState(() => _isConnecting = true);
                    final server = await ref.read(serversProvider.notifier).addServer(
                          name: name.isNotEmpty ? name : 'Server ($host)',
                          hostAddress: host,
                        );
                    if (mounted) {
                      setState(() => _isConnecting = false);
                      if (server != null) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Connected to ${server.name}!'),
                            backgroundColor: DiscordColors.green,
                          ),
                        );
                      } else {
                        setState(() => _addressError = 'Failed to connect to host at $host');
                      }
                    }
                  },
            child: _isConnecting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                  )
                : const Text('Add & Join Server', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  Widget _buildJoinByCodeTab() {
    return ListView(
      children: [
        const Text(
          'Enter an invite code provided by a server owner to join instantly.',
          style: TextStyle(color: DiscordColors.textMuted, fontSize: 12),
        ),
        const SizedBox(height: 16),
        const Text(
          'INVITE CODE OR SERVER TAG',
          style: TextStyle(color: DiscordColors.textMuted, fontSize: 11, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _inviteCodeController,
          style: const TextStyle(color: DiscordColors.textHeader),
          decoration: InputDecoration(
            filled: true,
            fillColor: DiscordColors.chatInput,
            hintText: 'e.g. rohit-lounge or my-pc',
            hintStyle: const TextStyle(color: DiscordColors.textMuted),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide.none),
          ),
        ),
        if (_inviteError != null) ...[
          const SizedBox(height: 8),
          Text(_inviteError!, style: const TextStyle(color: DiscordColors.red, fontSize: 12)),
        ],
        const SizedBox(height: 16),
        SizedBox(
          height: 42,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: DiscordColors.blurple,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
            onPressed: () async {
              final code = _inviteCodeController.text.trim();
              if (code.isEmpty) return;
              final server = await ref.read(serversProvider.notifier).joinByInviteCode(code);
              if (mounted) {
                if (server != null) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Joined ${server.name} via invite!'),
                      backgroundColor: DiscordColors.green,
                    ),
                  );
                } else {
                  setState(() => _inviteError = 'Invite code not found in directory');
                }
              }
            },
            child: const Text('Join Server', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  Widget _buildHostServerTab() {
    return ListView(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: DiscordColors.green.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: DiscordColors.green.withValues(alpha: 0.4)),
          ),
          child: const Row(
            children: [
              Icon(Icons.security_rounded, color: DiscordColors.green, size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  '100% Self-Hosted: All messages & channels will live exclusively on your computer.',
                  style: TextStyle(color: DiscordColors.textHeader, fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'SERVER NAME',
          style: TextStyle(color: DiscordColors.textMuted, fontSize: 11, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _hostNodeNameController,
          style: const TextStyle(color: DiscordColors.textHeader),
          decoration: InputDecoration(
            filled: true,
            fillColor: DiscordColors.chatInput,
            hintText: 'e.g. My Gaming Server',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'LOCAL PORT',
          style: TextStyle(color: DiscordColors.textMuted, fontSize: 11, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _hostPortController,
          style: const TextStyle(color: DiscordColors.textHeader),
          decoration: InputDecoration(
            filled: true,
            fillColor: DiscordColors.chatInput,
            hintText: '8080',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: DiscordColors.sidebar,
            borderRadius: BorderRadius.circular(6),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'To launch backend on your machine:',
                style: TextStyle(color: DiscordColors.textHeader, fontSize: 11, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 4),
              SelectableText(
                'cd backend_chat_app && mvn spring-boot:run',
                style: TextStyle(fontFamily: 'monospace', color: DiscordColors.green, fontSize: 11),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 42,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: DiscordColors.green,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
            icon: const Icon(Icons.rocket_launch_rounded, color: Colors.white, size: 18),
            label: const Text('Register & Host Node', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            onPressed: () async {
              final name = _hostNodeNameController.text.trim();
              final port = _hostPortController.text.trim();
              await ref.read(serversProvider.notifier).registerSelfHost(
                    name: name.isNotEmpty ? name : 'My Local Node',
                    port: port.isNotEmpty ? port : '8080',
                  );
              if (mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Registered local server "$name" on port $port!'),
                    backgroundColor: DiscordColors.green,
                  ),
                );
              }
            },
          ),
        ),
      ],
    );
  }
}
