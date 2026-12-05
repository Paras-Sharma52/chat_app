import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/api_constants.dart';
import '../../core/network/stomp_client.dart';
import '../../core/theme/discord_theme.dart';
import '../../providers/channel_provider.dart';
import '../../providers/di_providers.dart';

class ServerSettingsDialog extends ConsumerStatefulWidget {
  const ServerSettingsDialog({super.key});

  @override
  ConsumerState<ServerSettingsDialog> createState() => _ServerSettingsDialogState();
}

class _ServerSettingsDialogState extends ConsumerState<ServerSettingsDialog> {
  late TextEditingController _hostController;
  bool _isTesting = false;
  String? _testResult;

  @override
  void initState() {
    super.initState();
    _hostController = TextEditingController(text: ApiConstants.host);
  }

  @override
  void dispose() {
    _hostController.dispose();
    super.dispose();
  }

  Future<void> _testConnection() async {
    setState(() {
      _isTesting = true;
      _testResult = null;
    });

    final newHost = _hostController.text.trim();
    await ref.read(serverConfigProvider.notifier).updateHost(newHost);
    final ok = await ref.read(serverConfigProvider.notifier).checkConnection();

    setState(() {
      _isTesting = false;
      _testResult = ok
          ? 'Backend connected successfully!'
          : 'Could not reach backend at http://$newHost. Verify "mvn spring-boot:run" is running in backend directory.';
    });

    if (ok) {
      ref.read(channelsProvider.notifier).loadChannels();
    }
  }

  @override
  Widget build(BuildContext context) {
    final stompStatus = ref.watch(stompStatusProvider).value ?? StompStatus.disconnected;
    final serverConfig = ref.watch(serverConfigProvider);

    return Dialog(
      backgroundColor: DiscordColors.cardBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 480,
        constraints: const BoxConstraints(maxHeight: 560),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
                    'Backend & STOMP Settings',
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

            Expanded(
              child: ListView(
                children: [
                  // Status Card
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: DiscordColors.sidebar,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: DiscordColors.divider),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Text('STOMP WebSocket:', style: TextStyle(color: DiscordColors.textMuted, fontSize: 13)),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: stompStatus == StompStatus.connected
                                    ? DiscordColors.green.withValues(alpha: 0.2)
                                    : DiscordColors.red.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                stompStatus.name.toUpperCase(),
                                style: TextStyle(
                                  color: stompStatus == StompStatus.connected
                                      ? DiscordColors.green
                                      : DiscordColors.red,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Text('HTTP API Health:', style: TextStyle(color: DiscordColors.textMuted, fontSize: 13)),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: serverConfig.isBackendOnline
                                    ? DiscordColors.green.withValues(alpha: 0.2)
                                    : DiscordColors.yellow.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                serverConfig.isBackendOnline ? 'ONLINE' : 'OFFLINE / DEMO',
                                style: TextStyle(
                                  color: serverConfig.isBackendOnline
                                      ? DiscordColors.green
                                      : DiscordColors.yellow,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Host Field
                  const Text(
                    'SERVER HOST & PORT',
                    style: TextStyle(
                      color: DiscordColors.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _hostController,
                          style: const TextStyle(color: DiscordColors.textHeader),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: DiscordColors.chatInput,
                            hintText: 'localhost:8080',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(6),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: DiscordColors.blurple,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                        ),
                        onPressed: _isTesting ? null : _testConnection,
                        child: _isTesting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : const Text('Test', style: TextStyle(color: Colors.white)),
                      ),
                    ],
                  ),

                  if (_testResult != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _testResult!,
                      style: TextStyle(
                        color: _testResult!.contains('successfully') ? DiscordColors.green : DiscordColors.yellow,
                        fontSize: 12,
                      ),
                    ),
                  ],

                  const SizedBox(height: 16),

                  // Quick presets
                  const Text('PRESETS', style: TextStyle(color: DiscordColors.textMuted, fontSize: 11, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [
                      ActionChip(
                        label: const Text('Localhost (8080)', style: TextStyle(fontSize: 11)),
                        onPressed: () {
                          _hostController.text = 'localhost:8080';
                          _testConnection();
                        },
                      ),
                      ActionChip(
                        label: const Text('Android (10.0.2.2:8080)', style: TextStyle(fontSize: 11)),
                        onPressed: () {
                          _hostController.text = '10.0.2.2:8080';
                          _testConnection();
                        },
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Backend instructions
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: DiscordColors.chatInput,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'To launch Spring Boot Backend:',
                          style: TextStyle(color: DiscordColors.textHeader, fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                        SizedBox(height: 4),
                        SelectableText(
                          'cd C:\\Users\\rohit\\project\\backend_chat_app\nmvn spring-boot:run',
                          style: TextStyle(fontFamily: 'monospace', color: DiscordColors.green, fontSize: 11),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'The frontend runs out-of-the-box in prototype mode with simulated fallback and connects automatically as soon as the Spring Boot server boots!',
                          style: TextStyle(color: DiscordColors.textMuted, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
