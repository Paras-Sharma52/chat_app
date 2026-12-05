import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/discord_theme.dart';
import '../../models/channel_model.dart';
import '../../models/user_model.dart';
import '../../providers/channel_members_provider.dart';
import '../../providers/channel_provider.dart';

class ChannelItem extends ConsumerStatefulWidget {
  final ChannelModel channel;
  final bool isSelected;
  final VoidCallback onTap;

  const ChannelItem({
    super.key,
    required this.channel,
    required this.isSelected,
    required this.onTap,
  });

  @override
  ConsumerState<ChannelItem> createState() => _ChannelItemState();
}

class _ChannelItemState extends ConsumerState<ChannelItem> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final membersState = ref.watch(channelMembersProvider);
    final activeUsers = _getActiveUsersForChannel(membersState.allUsers);

    return DragTarget<Map<String, dynamic>>(
      onWillAcceptWithDetails: (details) {
        final data = details.data;
        final fromChannelId = data['fromChannelId']?.toString();
        // Allow dropping if from a different channel or from member list
        return fromChannelId != widget.channel.id;
      },
      onAcceptWithDetails: (details) {
        final data = details.data;
        final userId = data['userId']?.toString();
        final fromChannelId = data['fromChannelId']?.toString();
        if (userId != null) {
          ref.read(channelsProvider.notifier).moveUser(
                userId: userId,
                fromChannelId: fromChannelId,
                toChannelId: widget.channel.id,
              );
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Moved user to #${widget.channel.name}',
                style: const TextStyle(color: Colors.white),
              ),
              backgroundColor: DiscordColors.blurple,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      },
      builder: (context, candidateData, rejectedData) {
        final isDropTarget = candidateData.isNotEmpty;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Channel Header Pill
            MouseRegion(
              onEnter: (_) => setState(() => _isHovered = true),
              onExit: (_) => setState(() => _isHovered = false),
              child: InkWell(
                borderRadius: BorderRadius.circular(4),
                onTap: widget.onTap,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                  decoration: BoxDecoration(
                    color: isDropTarget
                        ? DiscordColors.blurple.withValues(alpha: 0.3)
                        : (widget.isSelected
                            ? DiscordColors.channelActive
                            : (_isHovered ? DiscordColors.channelHover : Colors.transparent)),
                    borderRadius: BorderRadius.circular(4),
                    border: isDropTarget
                        ? Border.all(color: DiscordColors.blurple, width: 1.5)
                        : null,
                  ),
                  child: Row(
                    children: [
                      // Icon: # for text, speaker for voice
                      Icon(
                        widget.channel.isVoice ? Icons.volume_up_rounded : Icons.tag_rounded,
                        size: 18,
                        color: widget.isSelected || _isHovered
                            ? DiscordColors.textHeader
                            : DiscordColors.textMuted,
                      ),
                      const SizedBox(width: 8),

                      // Channel Name
                      Expanded(
                        child: Text(
                          widget.channel.name,
                          style: TextStyle(
                            color: widget.isSelected
                                ? DiscordColors.textHeader
                                : (_isHovered
                                    ? DiscordColors.textNormal
                                    : DiscordColors.textMuted),
                            fontWeight:
                                widget.isSelected ? FontWeight.bold : FontWeight.w500,
                            fontSize: 14,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),

                      // User Count Badge if channel has users
                      if (widget.channel.activeUserIds.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: widget.channel.isVoice
                                ? DiscordColors.green.withValues(alpha: 0.2)
                                : DiscordColors.cardBg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: widget.channel.isVoice
                                  ? DiscordColors.green
                                  : DiscordColors.divider,
                              width: 1,
                            ),
                          ),
                          child: Text(
                            '${widget.channel.activeUserIds.length}',
                            style: TextStyle(
                              color: widget.channel.isVoice
                                  ? DiscordColors.green
                                  : DiscordColors.textMuted,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),

                      // Delete Channel Button on Hover (for custom channels)
                      if (_isHovered &&
                          widget.channel.name != 'general' &&
                          widget.channel.name != 'General Voice')
                        InkWell(
                          onTap: () {
                            ref
                                .read(channelsProvider.notifier)
                                .deleteChannel(widget.channel.id);
                          },
                          child: const Padding(
                            padding: EdgeInsets.only(left: 4),
                            child: Icon(
                              Icons.close_rounded,
                              size: 16,
                              color: DiscordColors.textMuted,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),

            // Active Connected Users (Discord-style Voice Channel or Channel Presence)
            if (activeUsers.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 28, right: 8, bottom: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: activeUsers.map((user) {
                    return _DraggableUserChip(
                      user: user,
                      channelId: widget.channel.id,
                      isVoice: widget.channel.isVoice,
                    );
                  }).toList(),
                ),
              ),
          ],
        );
      },
    );
  }

  List<UserModel> _getActiveUsersForChannel(List<UserModel> allUsers) {
    final activeIds = widget.channel.activeUserIds;
    if (activeIds.isEmpty) return [];

    return activeIds.map((id) {
      return allUsers.firstWhere(
        (u) => u.id == id,
        orElse: () => UserModel(
          id: id,
          username: 'User#$id',
          fullName: 'Member $id',
          isOnline: true,
        ),
      );
    }).toList();
  }
}

class _DraggableUserChip extends StatelessWidget {
  final UserModel user;
  final String channelId;
  final bool isVoice;

  const _DraggableUserChip({
    required this.user,
    required this.channelId,
    required this.isVoice,
  });

  @override
  Widget build(BuildContext context) {
    final payload = {
      'userId': user.id,
      'fromChannelId': channelId,
      'user': user,
    };

    return Draggable<Map<String, dynamic>>(
      data: payload,
      feedback: Material(
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: DiscordColors.blurple,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                color: Colors.black45,
                blurRadius: 8,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 10,
                backgroundColor: Colors.white,
                child: Text(
                  user.initials,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: DiscordColors.blurple,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                user.cleanName,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
      childWhenDragging: Opacity(
        opacity: 0.3,
        child: _buildUserRow(),
      ),
      child: Tooltip(
        message: 'Drag to move ${user.cleanName} to another channel',
        child: _buildUserRow(),
      ),
    );
  }

  Widget _buildUserRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          CircleAvatar(
            radius: 9,
            backgroundColor: DiscordColors.chatInput,
            child: Text(
              user.initials,
              style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.bold,
                color: DiscordColors.textNormal,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              user.cleanName,
              style: const TextStyle(
                color: DiscordColors.textMuted,
                fontSize: 12,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (isVoice)
            const Icon(
              Icons.mic_rounded,
              size: 13,
              color: DiscordColors.green,
            ),
        ],
      ),
    );
  }
}
