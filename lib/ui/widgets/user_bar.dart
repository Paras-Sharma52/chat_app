import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/discord_theme.dart';
import '../../providers/auth_provider.dart';
import '../dialogs/quick_join_dialog.dart';
import '../dialogs/server_settings_dialog.dart';

class UserBar extends ConsumerStatefulWidget {
  const UserBar({super.key});

  @override
  ConsumerState<UserBar> createState() => _UserBarState();
}

class _UserBarState extends ConsumerState<UserBar> {
  bool _isMuted = false;
  bool _isDeafened = false;

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final user = authState.user;

    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      color: DiscordColors.cardBg,
      child: Row(
        children: [
          // User Avatar & Name
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () {
                showDialog(
                  context: context,
                  builder: (context) => const QuickJoinDialog(),
                );
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Row(
                  children: [
                    Stack(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: DiscordColors.blurple,
                          child: Text(
                            user?.initials ?? 'G',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: DiscordColors.green,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: DiscordColors.cardBg,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.cleanName ?? 'Guest User',
                            style: const TextStyle(
                              color: DiscordColors.textHeader,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            user?.discriminator ?? '#0000',
                            style: const TextStyle(
                              color: DiscordColors.textMuted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Control Icons (Mute, Deafen, Settings)
          _ControlButton(
            icon: _isMuted ? Icons.mic_off_rounded : Icons.mic_rounded,
            color: _isMuted ? DiscordColors.red : DiscordColors.textMuted,
            tooltip: _isMuted ? 'Unmute' : 'Mute',
            onTap: () => setState(() => _isMuted = !_isMuted),
          ),
          _ControlButton(
            icon: _isDeafened ? Icons.headset_off_rounded : Icons.headset_rounded,
            color: _isDeafened ? DiscordColors.red : DiscordColors.textMuted,
            tooltip: _isDeafened ? 'Undeafen' : 'Deafen',
            onTap: () => setState(() => _isDeafened = !_isDeafened),
          ),
          _ControlButton(
            icon: Icons.settings_rounded,
            color: DiscordColors.textMuted,
            tooltip: 'User & Server Settings',
            onTap: () {
              showDialog(
                context: context,
                builder: (context) => const ServerSettingsDialog(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ControlButton extends StatefulWidget {
  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback onTap;

  const _ControlButton({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onTap,
  });

  @override
  State<_ControlButton> createState() => _ControlButtonState();
}

class _ControlButtonState extends State<_ControlButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: Tooltip(
        message: widget.tooltip,
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: widget.onTap,
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: _isHovered ? DiscordColors.channelHover : Colors.transparent,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Icon(
              widget.icon,
              size: 18,
              color: _isHovered ? DiscordColors.textHeader : widget.color,
            ),
          ),
        ),
      ),
    );
  }
}
