import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/discord_theme.dart';
import '../../models/user_model.dart';
import '../../providers/channel_members_provider.dart';

class MemberSidebar extends ConsumerWidget {
  const MemberSidebar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membersState = ref.watch(channelMembersProvider);
    final users = membersState.allUsers;

    final onlineUsers = users.where((u) => u.isOnline).toList();
    final offlineUsers = users.where((u) => !u.isOnline).toList();

    return Container(
      width: 240,
      color: DiscordColors.sidebar,
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        children: [
          // Drag Hint Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: DiscordColors.cardBg,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: DiscordColors.divider),
            ),
            child: const Row(
              children: [
                Icon(Icons.touch_app_rounded, size: 14, color: DiscordColors.blurple),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Drag members to any channel to move them!',
                    style: TextStyle(fontSize: 10, color: DiscordColors.textMuted),
                  ),
                ),
              ],
            ),
          ),

          // ONLINE MEMBERS
          _MemberGroupHeader(title: 'ONLINE', count: onlineUsers.length),
          for (final user in onlineUsers)
            _DraggableMemberTile(user: user),

          const SizedBox(height: 16),

          // OFFLINE MEMBERS
          if (offlineUsers.isNotEmpty) ...[
            _MemberGroupHeader(title: 'OFFLINE', count: offlineUsers.length),
            for (final user in offlineUsers)
              _DraggableMemberTile(user: user),
          ],
        ],
      ),
    );
  }
}

class _MemberGroupHeader extends StatelessWidget {
  final String title;
  final int count;

  const _MemberGroupHeader({required this.title, required this.count});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Text(
        '$title — $count',
        style: const TextStyle(
          color: DiscordColors.textMuted,
          fontWeight: FontWeight.bold,
          fontSize: 11,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _DraggableMemberTile extends StatefulWidget {
  final UserModel user;

  const _DraggableMemberTile({required this.user});

  @override
  State<_DraggableMemberTile> createState() => _DraggableMemberTileState();
}

class _DraggableMemberTileState extends State<_DraggableMemberTile> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final payload = {
      'userId': user.id,
      'fromChannelId': null,
      'user': user,
    };

    return Draggable<Map<String, dynamic>>(
      data: payload,
      feedback: Material(
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: DiscordColors.blurple,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                color: Colors.black54,
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: Colors.white,
                child: Text(
                  user.initials,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: DiscordColors.blurple,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                user.username,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
      childWhenDragging: Opacity(
        opacity: 0.3,
        child: _buildTile(user),
      ),
      child: _buildTile(user),
    );
  }

  Widget _buildTile(UserModel user) {
    final isBot = user.username.toLowerCase().contains('bot');

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: InkWell(
        borderRadius: BorderRadius.circular(4),
        onTap: () {
          _showUserProfileModal(context, user);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: _isHovered ? DiscordColors.channelHover : Colors.transparent,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Row(
            children: [
              // Avatar with Online dot
              Stack(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: isBot ? DiscordColors.blurple : DiscordColors.cardBg,
                    child: Text(
                      user.initials,
                      style: const TextStyle(
                        color: DiscordColors.textHeader,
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
                        color: user.isOnline ? DiscordColors.green : DiscordColors.textMuted,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: DiscordColors.sidebar,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 10),

              // Username + Discriminator
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            user.cleanName,
                            style: TextStyle(
                              color: _isHovered ? DiscordColors.textHeader : DiscordColors.textNormal,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isBot) ...[
                          const SizedBox(width: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                            decoration: BoxDecoration(
                              color: DiscordColors.blurple,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'APP',
                              style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      user.discriminator,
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
    );
  }

  void _showUserProfileModal(BuildContext context, UserModel user) {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: DiscordColors.cardBg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Container(
            width: 300,
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: DiscordColors.blurple,
                  child: Text(
                    user.initials,
                    style: const TextStyle(fontSize: 28, color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  user.username,
                  style: const TextStyle(
                    color: DiscordColors.textHeader,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                Text(
                  'User ID: ${user.id}',
                  style: const TextStyle(color: DiscordColors.textMuted, fontSize: 11),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: DiscordColors.sidebar,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: user.isOnline ? DiscordColors.green : DiscordColors.textMuted,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        user.isOnline ? 'Online • Ready to chat' : 'Offline',
                        style: const TextStyle(color: DiscordColors.textNormal, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Tip: You can drag this user from the member list directly into any channel in the sidebar!',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: DiscordColors.textMuted, fontSize: 11),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
