import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/stomp_client.dart';
import '../../core/theme/discord_theme.dart';
import '../../models/server_model.dart';
import '../../providers/di_providers.dart';
import '../../providers/server_provider.dart';
import '../dialogs/join_or_host_server_dialog.dart';
import '../dialogs/server_settings_dialog.dart';

class ServerRail extends ConsumerWidget {
  const ServerRail({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stompStatus = ref.watch(stompStatusProvider).value ?? StompStatus.disconnected;
    final serverConfig = ref.watch(serverConfigProvider);
    final serversState = ref.watch(serversProvider);
    final servers = serversState.servers;
    final activeServerId = serversState.activeServerId;

    return Container(
      width: 72,
      color: DiscordColors.serverRail,
      child: Column(
        children: [
          const SizedBox(height: 12),
          // Direct Messages / Discord Home Icon
          _RailIconButton(
            tooltip: 'Direct Messages & Home',
            isSelected: false,
            child: const Icon(Icons.forum_rounded, color: DiscordColors.textNormal, size: 26),
            onTap: () {},
          ),
          const SizedBox(height: 8),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Divider(color: DiscordColors.divider, thickness: 2, height: 2),
          ),
          const SizedBox(height: 8),

          // Dynamic List of Decentralized Servers
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.zero,
              itemCount: servers.length,
              itemBuilder: (context, index) {
                final s = servers[index];
                final isSelected = s.id == activeServerId;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _ServerIconItem(
                    server: s,
                    isSelected: isSelected,
                    onTap: () {
                      ref.read(serversProvider.notifier).switchServer(s.id);
                    },
                  ),
                );
              },
            ),
          ),

          // Add / Host Server Button (+)
          _RailIconButton(
            tooltip: 'Add Server by IP or Host My Own',
            isSelected: false,
            child: const Icon(Icons.add_rounded, color: DiscordColors.green, size: 28),
            onTap: () {
              showDialog(
                context: context,
                builder: (context) => const JoinOrHostServerDialog(),
              );
            },
          ),

          // Refresh Server Health
          _RailIconButton(
            tooltip: 'Refresh All Server Statuses',
            isSelected: false,
            child: Icon(
              Icons.sync_rounded,
              color: serversState.isCheckingHealth ? DiscordColors.blurple : DiscordColors.textMuted,
              size: 20,
            ),
            onTap: () {
              ref.read(serversProvider.notifier).checkAllHealth();
            },
          ),

          const SizedBox(height: 8),

          // STOMP Status Indicator Badge
          Tooltip(
            message: 'Active Node: ${serverConfig.host}\nSTOMP: ${stompStatus.name.toUpperCase()}\nClick to configure',
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                showDialog(
                  context: context,
                  builder: (context) => const ServerSettingsDialog(),
                );
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: DiscordColors.cardBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _statusColor(stompStatus).withValues(alpha: 0.5),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: _statusColor(stompStatus),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: _statusColor(stompStatus).withValues(alpha: 0.6),
                            blurRadius: 6,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Icon(
                      Icons.dns_rounded,
                      size: 16,
                      color: DiscordColors.textMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _statusColor(StompStatus status) {
    switch (status) {
      case StompStatus.connected:
        return DiscordColors.green;
      case StompStatus.connecting:
        return DiscordColors.yellow;
      case StompStatus.error:
      case StompStatus.disconnected:
        return DiscordColors.red;
    }
  }
}

class _ServerIconItem extends StatefulWidget {
  final ServerModel server;
  final bool isSelected;
  final VoidCallback onTap;

  const _ServerIconItem({
    required this.server,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<_ServerIconItem> createState() => _ServerIconItemState();
}

class _ServerIconItemState extends State<_ServerIconItem> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.isSelected || _isHovered;
    final server = widget.server;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: Tooltip(
        message: '${server.name}\nHost: ${server.hostAddress}\nStatus: ${server.isOnline ? "Online" : "Host Offline"}',
        preferBelow: false,
        child: Stack(
          alignment: Alignment.centerLeft,
          children: [
            // Left Pill Indicator
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 4,
              height: widget.isSelected ? 40 : (_isHovered ? 20 : 0),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.horizontal(right: Radius.circular(4)),
              ),
            ),

            // Server Icon Container
            Center(
              child: Stack(
                children: [
                  InkWell(
                    onTap: widget.onTap,
                    borderRadius: BorderRadius.circular(active ? 16 : 24),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: widget.isSelected
                            ? DiscordColors.blurple
                            : (_isHovered ? DiscordColors.blurple : DiscordColors.chatInput),
                        borderRadius: BorderRadius.circular(active ? 16 : 24),
                      ),
                      child: Center(
                        child: Text(
                          server.initials,
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: server.initials.length > 2 ? 12 : 15,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Host Online / Offline Dot
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: server.isOnline ? DiscordColors.green : DiscordColors.red,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: DiscordColors.serverRail,
                          width: 2,
                        ),
                      ),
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

class _RailIconButton extends StatefulWidget {
  final Widget child;
  final String tooltip;
  final bool isSelected;
  final VoidCallback onTap;

  const _RailIconButton({
    required this.child,
    required this.tooltip,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<_RailIconButton> createState() => _RailIconButtonState();
}

class _RailIconButtonState extends State<_RailIconButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.isSelected || _isHovered;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: Tooltip(
        message: widget.tooltip,
        preferBelow: false,
        child: Stack(
          alignment: Alignment.centerLeft,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 4,
              height: widget.isSelected ? 40 : (_isHovered ? 20 : 0),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.horizontal(right: Radius.circular(4)),
              ),
            ),
            Center(
              child: InkWell(
                onTap: widget.onTap,
                borderRadius: BorderRadius.circular(active ? 16 : 24),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: widget.isSelected
                        ? DiscordColors.blurple
                        : (_isHovered ? DiscordColors.blurple : DiscordColors.chatInput),
                    borderRadius: BorderRadius.circular(active ? 16 : 24),
                  ),
                  child: Center(child: widget.child),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
