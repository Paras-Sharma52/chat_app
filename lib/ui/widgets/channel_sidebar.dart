import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/discord_theme.dart';
import '../../models/channel_model.dart';
import '../../models/server_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/channel_provider.dart';
import '../../providers/server_provider.dart';
import '../dialogs/create_channel_dialog.dart';
import '../dialogs/quick_join_dialog.dart';
import 'channel_item.dart';
import 'user_bar.dart';

class ChannelSidebar extends ConsumerStatefulWidget {
  const ChannelSidebar({super.key});

  @override
  ConsumerState<ChannelSidebar> createState() => _ChannelSidebarState();
}

class _ChannelSidebarState extends ConsumerState<ChannelSidebar> {
  bool _isReorderMode = false;

  @override
  Widget build(BuildContext context) {
    final channelsState = ref.watch(channelsProvider);
    final authState = ref.watch(authProvider);
    final activeServer = ref.watch(activeServerProvider);
    final activeChannel = channelsState.activeChannel;

    return Container(
      width: 240,
      color: DiscordColors.sidebar,
      child: Column(
        children: [
          // 1. Dynamic Server Header
          _ServerHeader(
            server: activeServer,
            onTap: () {
              if (activeServer != null) {
                _showServerMenu(context, activeServer);
              }
            },
          ),

          // 2. Guest Quick-Join Banner (if unauthenticated or guest)
          if (authState.user == null || authState.user!.cleanName == 'Guest')
            _QuickJoinBanner(
              onTap: () {
                showDialog(
                  context: context,
                  builder: (context) => const QuickJoinDialog(),
                );
              },
            ),

          // 3. Channels List (Supports Reorderable drag and drop)
          Expanded(
            child: channelsState.isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: DiscordColors.blurple),
                  )
                : _buildChannelSections(
                    channelsState.channels,
                    activeChannel?.id,
                  ),
          ),

          // 4. User Bar at bottom
          const UserBar(),
        ],
      ),
    );
  }

  Widget _buildChannelSections(List<ChannelModel> allChannels, String? activeId) {
    final textChannels = allChannels.where((c) => !c.isVoice).toList();
    final voiceChannels = allChannels.where((c) => c.isVoice).toList();

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        // Text Channels Section Header
        _SectionHeader(
          title: 'TEXT CHANNELS',
          isReordering: _isReorderMode,
          onToggleReorder: () {
            setState(() => _isReorderMode = !_isReorderMode);
          },
          onAdd: () {
            showDialog(
              context: context,
              builder: (context) => const CreateChannelDialog(initialType: 'TEXT'),
            );
          },
        ),

        // Text Channels Items
        if (_isReorderMode)
          _buildReorderableList(allChannels)
        else ...[
          for (final ch in textChannels)
            ChannelItem(
              key: ValueKey(ch.id),
              channel: ch,
              isSelected: ch.id == activeId,
              onTap: () {
                ref.read(channelsProvider.notifier).selectChannel(ch.id);
              },
            ),

          const SizedBox(height: 16),

          // Voice Channels Section Header
          _SectionHeader(
            title: 'VOICE CHANNELS',
            isReordering: false,
            onAdd: () {
              showDialog(
                context: context,
                builder: (context) => const CreateChannelDialog(initialType: 'VOICE'),
              );
            },
          ),

          // Voice Channels Items
          for (final ch in voiceChannels)
            ChannelItem(
              key: ValueKey(ch.id),
              channel: ch,
              isSelected: ch.id == activeId,
              onTap: () {
                ref.read(channelsProvider.notifier).selectChannel(ch.id);
              },
            ),
        ],
      ],
    );
  }

  Widget _buildReorderableList(List<ChannelModel> channels) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: DiscordColors.blurple.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: DiscordColors.blurple.withValues(alpha: 0.4)),
            ),
            child: const Row(
              children: [
                Icon(Icons.drag_indicator_rounded, size: 16, color: DiscordColors.blurple),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Drag channels to reorder community',
                    style: TextStyle(fontSize: 11, color: DiscordColors.textNormal),
                  ),
                ),
              ],
            ),
          ),
          ReorderableListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: channels.length,
            onReorder: (oldIndex, newIndex) {
              ref.read(channelsProvider.notifier).reorderChannels(oldIndex, newIndex);
            },
            itemBuilder: (context, index) {
              final ch = channels[index];
              return Container(
                key: ValueKey('reorder-${ch.id}'),
                margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: DiscordColors.chatInput,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  children: [
                    Icon(
                      ch.isVoice ? Icons.volume_up_rounded : Icons.tag_rounded,
                      size: 16,
                      color: DiscordColors.textMuted,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        ch.name,
                        style: const TextStyle(
                          color: DiscordColors.textHeader,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.menu_rounded,
                      size: 18,
                      color: DiscordColors.textMuted,
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _showServerMenu(BuildContext context, ServerModel server) {
    showModalBottomSheet(
      context: context,
      backgroundColor: DiscordColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.share_rounded, color: DiscordColors.green),
                  title: const Text('Invite Friends', style: TextStyle(color: DiscordColors.textHeader)),
                  subtitle: Text(
                    'Node: ${server.hostAddress} • Code: ${server.inviteCode}',
                    style: const TextStyle(color: DiscordColors.textMuted, fontSize: 11),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        backgroundColor: DiscordColors.cardBg,
                        title: const Text('Share Community Node', style: TextStyle(color: DiscordColors.textHeader)),
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Friends can join directly via this address:'),
                            const SizedBox(height: 8),
                            SelectableText(
                              server.hostAddress,
                              style: const TextStyle(color: DiscordColors.green, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Done')),
                        ],
                      ),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.add_circle_outline_rounded, color: DiscordColors.blurple),
                  title: const Text('Create Channel', style: TextStyle(color: DiscordColors.textHeader)),
                  onTap: () {
                    Navigator.pop(context);
                    showDialog(
                      context: context,
                      builder: (context) => const CreateChannelDialog(),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.swap_vert_rounded, color: DiscordColors.green),
                  title: const Text('Reorder Channels', style: TextStyle(color: DiscordColors.textHeader)),
                  onTap: () {
                    Navigator.pop(context);
                    setState(() => _isReorderMode = !_isReorderMode);
                  },
                ),
                if (!server.isSelfHosted)
                  ListTile(
                    leading: const Icon(Icons.delete_outline_rounded, color: DiscordColors.red),
                    title: const Text('Remove Server from Rail', style: TextStyle(color: DiscordColors.red)),
                    onTap: () {
                      Navigator.pop(context);
                      ref.read(serversProvider.notifier).removeServer(server.id);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ServerHeader extends StatelessWidget {
  final ServerModel? server;
  final VoidCallback onTap;

  const _ServerHeader({
    required this.server,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final name = server?.name ?? 'Discord Dev Community';
    final host = server?.hostAddress ?? 'localhost:8080';
    final isOnline = server?.isOnline ?? true;

    return InkWell(
      onTap: onTap,
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: const BoxDecoration(
          color: DiscordColors.sidebar,
          border: Border(
            bottom: BorderSide(color: DiscordColors.divider, width: 1.5),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.only(right: 6),
                        decoration: BoxDecoration(
                          color: isOnline ? DiscordColors.green : DiscordColors.red,
                          shape: BoxShape.circle,
                        ),
                      ),
                      Flexible(
                        child: Text(
                          name,
                          style: const TextStyle(
                            color: DiscordColors.textHeader,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    host,
                    style: const TextStyle(
                      color: DiscordColors.textMuted,
                      fontSize: 10,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: DiscordColors.textHeader,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final bool isReordering;
  final VoidCallback? onToggleReorder;
  final VoidCallback onAdd;

  const _SectionHeader({
    required this.title,
    this.isReordering = false,
    this.onToggleReorder,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: DiscordColors.textMuted,
                fontWeight: FontWeight.bold,
                fontSize: 11,
                letterSpacing: 0.5,
              ),
            ),
          ),
          if (onToggleReorder != null)
            Tooltip(
              message: isReordering ? 'Done reordering' : 'Reorder channels',
              child: InkWell(
                onTap: onToggleReorder,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    isReordering ? Icons.check_rounded : Icons.swap_vert_rounded,
                    size: 16,
                    color: isReordering ? DiscordColors.green : DiscordColors.textMuted,
                  ),
                ),
              ),
            ),
          Tooltip(
            message: 'Create Channel',
            child: InkWell(
              onTap: onAdd,
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(
                  Icons.add_rounded,
                  size: 18,
                  color: DiscordColors.textMuted,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickJoinBanner extends StatelessWidget {
  final VoidCallback onTap;

  const _QuickJoinBanner({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: DiscordColors.blurple.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: DiscordColors.blurple.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.bolt_rounded, color: DiscordColors.yellow, size: 16),
              SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Instant Discord Tag',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Quick-join with your name to get your unique #discriminator tag & JWT token.',
            style: TextStyle(
              color: DiscordColors.textNormal,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 28,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: DiscordColors.blurple,
                foregroundColor: Colors.white,
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              onPressed: onTap,
              child: const Text('Quick Onboard', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}
