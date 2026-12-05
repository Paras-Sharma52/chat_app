import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/discord_theme.dart';
import '../../models/channel_model.dart';
import '../../models/message_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/channel_members_provider.dart';
import '../../providers/channel_provider.dart';
import '../../providers/message_provider.dart';
import '../../providers/server_provider.dart';
import 'chat_input_bar.dart';
import 'message_bubble.dart';

class ChatArea extends ConsumerStatefulWidget {
  final bool isMemberSidebarOpen;
  final VoidCallback onToggleMemberSidebar;
  final VoidCallback? onOpenDrawer;

  const ChatArea({
    super.key,
    required this.isMemberSidebarOpen,
    required this.onToggleMemberSidebar,
    this.onOpenDrawer,
  });

  @override
  ConsumerState<ChatArea> createState() => _ChatAreaState();
}

class _ChatAreaState extends ConsumerState<ChatArea> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final activeChannel = ref.watch(activeChannelProvider);
    final activeServer = ref.watch(activeServerProvider);
    final messages = ref.watch(currentChannelMessagesProvider);

    // Auto-scroll on new messages
    ref.listen(currentChannelMessagesProvider, (prev, next) {
      if ((prev?.length ?? 0) < next.length) {
        _scrollToBottom();
      }
    });

    if (activeChannel == null) {
      return Container(
        color: DiscordColors.background,
        child: const Center(
          child: Text(
            'Select a channel to start chatting',
            style: TextStyle(color: DiscordColors.textMuted),
          ),
        ),
      );
    }

    return Container(
      color: DiscordColors.background,
      child: Column(
        children: [
          // 1. Top Channel Header Bar
          _ChannelHeaderBar(
            channel: activeChannel,
            isMemberSidebarOpen: widget.isMemberSidebarOpen,
            onToggleMemberSidebar: widget.onToggleMemberSidebar,
            onOpenDrawer: widget.onOpenDrawer,
          ),

          // Host Offline Alert Banner (if peer host PC is offline)
          if (activeServer != null && !activeServer.isOnline)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: DiscordColors.red.withValues(alpha: 0.2),
              child: Row(
                children: [
                  const Icon(Icons.cloud_off_rounded, color: DiscordColors.red, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Host node at ${activeServer.hostAddress} is unreachable. Waiting for host to turn on their computer.',
                      style: const TextStyle(color: DiscordColors.textHeader, fontSize: 12),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      ref.read(serversProvider.notifier).checkAllHealth();
                    },
                    child: const Text('Retry', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),

          // 2. Chat / Voice Body
          Expanded(
            child: activeChannel.isVoice
                ? _VoiceChannelView(channel: activeChannel)
                : _TextChannelView(
                    channel: activeChannel,
                    messages: messages,
                    scrollController: _scrollController,
                  ),
          ),

          // 3. Message Input (for text channels or text in voice)
          if (!activeChannel.isVoice)
            ChatInputBar(channel: activeChannel),
        ],
      ),
    );
  }
}

class _ChannelHeaderBar extends StatelessWidget {
  final ChannelModel channel;
  final bool isMemberSidebarOpen;
  final VoidCallback onToggleMemberSidebar;
  final VoidCallback? onOpenDrawer;

  const _ChannelHeaderBar({
    required this.channel,
    required this.isMemberSidebarOpen,
    required this.onToggleMemberSidebar,
    this.onOpenDrawer,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: DiscordColors.background,
        border: Border(
          bottom: BorderSide(color: DiscordColors.divider, width: 1.5),
        ),
      ),
      child: Row(
        children: [
          if (onOpenDrawer != null) ...[
            IconButton(
              tooltip: 'Open Channels & Servers',
              icon: const Icon(Icons.menu_rounded, color: DiscordColors.textHeader, size: 22),
              onPressed: onOpenDrawer,
            ),
            const SizedBox(width: 4),
          ],
          Icon(
            channel.isVoice ? Icons.volume_up_rounded : Icons.tag_rounded,
            color: DiscordColors.textMuted,
            size: 22,
          ),
          const SizedBox(width: 8),
          Text(
            channel.name,
            style: const TextStyle(
              color: DiscordColors.textHeader,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          if (channel.description != null && channel.description!.isNotEmpty) ...[
            const SizedBox(width: 12),
            Container(width: 1, height: 16, color: DiscordColors.divider),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                channel.description!,
                style: const TextStyle(
                  color: DiscordColors.textMuted,
                  fontSize: 12,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ] else
            const Spacer(),

          // Actions on right
          IconButton(
            tooltip: 'Notification Settings',
            icon: const Icon(Icons.notifications_rounded, color: DiscordColors.textNormal, size: 20),
            onPressed: () {},
          ),
          IconButton(
            tooltip: 'Pinned Messages',
            icon: const Icon(Icons.push_pin_rounded, color: DiscordColors.textNormal, size: 20),
            onPressed: () {},
          ),
          IconButton(
            tooltip: isMemberSidebarOpen ? 'Hide Member List' : 'Show Member List',
            icon: Icon(
              Icons.people_alt_rounded,
              color: isMemberSidebarOpen ? DiscordColors.textHeader : DiscordColors.textMuted,
              size: 20,
            ),
            onPressed: onToggleMemberSidebar,
          ),
        ],
      ),
    );
  }
}

class _TextChannelView extends StatelessWidget {
  final ChannelModel channel;
  final List<MessageModel> messages;
  final ScrollController scrollController;

  const _TextChannelView({
    required this.channel,
    required this.messages,
    required this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      controller: scrollController,
      padding: const EdgeInsets.symmetric(vertical: 16),
      itemCount: messages.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          // Channel Welcome Hero Banner
          return _ChannelWelcomeHero(channel: channel);
        }

        final msgIndex = index - 1;
        final msg = messages[msgIndex];
        final prevMsg = msgIndex > 0 ? messages[msgIndex - 1] : null;

        // Check if consecutive from same user within 4 minutes
        final isConsecutive = prevMsg != null &&
            prevMsg.senderId == msg.senderId &&
            msg.timestamp.difference(prevMsg.timestamp).inMinutes < 4;

        return MessageBubble(
          key: ValueKey(msg.id),
          message: msg,
          isConsecutive: isConsecutive,
        );
      },
    );
  }
}

class _ChannelWelcomeHero extends StatelessWidget {
  final ChannelModel channel;

  const _ChannelWelcomeHero({required this.channel});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: const BoxDecoration(
              color: DiscordColors.chatInput,
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Icon(Icons.tag_rounded, size: 40, color: DiscordColors.textHeader),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Welcome to #${channel.name}!',
            style: const TextStyle(
              color: DiscordColors.textHeader,
              fontWeight: FontWeight.bold,
              fontSize: 28,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'This is the start of the #${channel.name} channel. Feel free to drag-and-drop members into this channel or reorder channels in the sidebar!',
            style: const TextStyle(
              color: DiscordColors.textMuted,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 16),
          const Divider(color: DiscordColors.divider, height: 1),
        ],
      ),
    );
  }
}

class _VoiceChannelView extends ConsumerWidget {
  final ChannelModel channel;

  const _VoiceChannelView({required this.channel});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membersState = ref.watch(channelMembersProvider);
    final authState = ref.watch(authProvider);
    final currentUser = authState.user;

    final inChannelUsers = channel.activeUserIds.map((id) {
      return membersState.allUsers.firstWhere(
        (u) => u.id == id,
        orElse: () => UserModel(
          id: id,
          username: 'User#$id',
          fullName: 'Member $id',
          isOnline: true,
        ),
      );
    }).toList();

    final isInVoice = currentUser != null && channel.activeUserIds.contains(currentUser.id);

    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Voice Room Banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: DiscordColors.cardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: DiscordColors.divider),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: DiscordColors.green.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.volume_up_rounded, color: DiscordColors.green, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Voice Connected / ${channel.name}',
                        style: const TextStyle(
                          color: DiscordColors.textHeader,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const Text(
                        'RTC Connected • 24ms • Drag users into this room to talk',
                        style: TextStyle(color: DiscordColors.green, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isInVoice ? DiscordColors.red : DiscordColors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: Icon(isInVoice ? Icons.call_end_rounded : Icons.call_rounded, size: 18),
                  label: Text(isInVoice ? 'Disconnect' : 'Join Voice'),
                  onPressed: () {
                    if (currentUser == null) return;
                    if (isInVoice) {
                      ref.read(channelsProvider.notifier).moveUser(
                            userId: currentUser.id,
                            fromChannelId: channel.id,
                            toChannelId: 'ch-general',
                          );
                    } else {
                      ref.read(channelsProvider.notifier).moveUser(
                            userId: currentUser.id,
                            toChannelId: channel.id,
                          );
                    }
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // User Tiles Grid
          Expanded(
            child: inChannelUsers.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.headset_mic_rounded, size: 48, color: DiscordColors.textMuted),
                        SizedBox(height: 12),
                        Text(
                          'No one is in this voice lounge yet.',
                          style: TextStyle(color: DiscordColors.textHeader, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Click "Join Voice" or drag members here from the member list!',
                          style: TextStyle(color: DiscordColors.textMuted, fontSize: 13),
                        ),
                      ],
                    ),
                  )
                : GridView.builder(
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 220,
                      childAspectRatio: 1.2,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                    ),
                    itemCount: inChannelUsers.length,
                    itemBuilder: (context, index) {
                      final u = inChannelUsers[index];
                      return Container(
                        decoration: BoxDecoration(
                          color: DiscordColors.cardBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: DiscordColors.green.withValues(alpha: 0.5),
                            width: 2,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircleAvatar(
                              radius: 30,
                              backgroundColor: DiscordColors.blurple,
                              child: Text(
                                u.initials,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 22,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              u.cleanName,
                              style: const TextStyle(
                                color: DiscordColors.textHeader,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              u.discriminator,
                              style: const TextStyle(
                                color: DiscordColors.textMuted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
