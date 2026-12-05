import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/discord_theme.dart';
import '../../providers/channel_provider.dart';

class CreateChannelDialog extends ConsumerStatefulWidget {
  final String initialType;

  const CreateChannelDialog({super.key, this.initialType = 'TEXT'});

  @override
  ConsumerState<CreateChannelDialog> createState() => _CreateChannelDialogState();
}

class _CreateChannelDialogState extends ConsumerState<CreateChannelDialog> {
  final _nameController = TextEditingController();
  late String _channelType;

  @override
  void initState() {
    super.initState();
    _channelType = widget.initialType;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: DiscordColors.cardBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 440,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Create Channel',
                    style: TextStyle(
                      color: DiscordColors.textHeader,
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: DiscordColors.textMuted),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'CHANNEL TYPE',
              style: TextStyle(
                color: DiscordColors.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),

            // Text Channel Option
            _ChannelTypeRadio(
              title: 'Text',
              subtitle: 'Post images, stickers, opinions, and puns',
              icon: Icons.tag_rounded,
              isSelected: _channelType == 'TEXT',
              onTap: () => setState(() => _channelType = 'TEXT'),
            ),
            const SizedBox(height: 8),

            // Voice Channel Option
            _ChannelTypeRadio(
              title: 'Voice',
              subtitle: 'Hang out together with voice, video, and screen share',
              icon: Icons.volume_up_rounded,
              isSelected: _channelType == 'VOICE',
              onTap: () => setState(() => _channelType = 'VOICE'),
            ),
            const SizedBox(height: 16),

            // Channel Name Input
            const Text(
              'CHANNEL NAME',
              style: TextStyle(
                color: DiscordColors.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _nameController,
              autofocus: true,
              style: const TextStyle(color: DiscordColors.textHeader),
              decoration: InputDecoration(
                filled: true,
                fillColor: DiscordColors.chatInput,
                prefixIcon: Icon(
                  _channelType == 'VOICE' ? Icons.volume_up_rounded : Icons.tag_rounded,
                  color: DiscordColors.textMuted,
                ),
                hintText: _channelType == 'VOICE' ? 'gaming-lounge' : 'new-channel',
                hintStyle: const TextStyle(color: DiscordColors.textMuted),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              ),
            ),
            const SizedBox(height: 24),

            // Actions
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel', style: TextStyle(color: DiscordColors.textHeader)),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: DiscordColors.blurple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  ),
                  onPressed: () {
                    final name = _nameController.text.trim();
                    if (name.isEmpty) return;
                    ref.read(channelsProvider.notifier).createChannel(
                          name: name,
                          type: _channelType,
                        );
                    Navigator.pop(context);
                  },
                  child: const Text('Create Channel', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ChannelTypeRadio extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _ChannelTypeRadio({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? DiscordColors.channelActive : DiscordColors.sidebar,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? DiscordColors.blurple : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: DiscordColors.textHeader, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: DiscordColors.textHeader,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: DiscordColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? DiscordColors.blurple : DiscordColors.textMuted,
                  width: 2,
                ),
                color: isSelected ? DiscordColors.blurple : Colors.transparent,
              ),
              child: isSelected
                  ? const Icon(Icons.check, size: 12, color: Colors.white)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
