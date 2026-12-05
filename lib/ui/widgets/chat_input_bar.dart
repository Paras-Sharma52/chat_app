import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/discord_theme.dart';
import '../../models/channel_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/message_provider.dart';

class ChatInputBar extends ConsumerStatefulWidget {
  final ChannelModel channel;

  const ChatInputBar({super.key, required this.channel});

  @override
  ConsumerState<ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends ConsumerState<ChatInputBar> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _canSend = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      final hasText = _controller.text.trim().isNotEmpty;
      if (hasText != _canSend) {
        setState(() => _canSend = hasText);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _sendMessage() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    final authState = ref.read(authProvider);
    final user = authState.user;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please quick-join or login first to send messages!')),
      );
      return;
    }

    ref.read(messagesProvider.notifier).sendMessage(
          content: text,
          channelId: widget.channel.id,
          sender: user,
        );

    _controller.clear();
    _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Container(
        decoration: BoxDecoration(
          color: DiscordColors.chatInput,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Attach / Plus Button
            IconButton(
              tooltip: 'Attach or quick snippet',
              icon: Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  color: DiscordColors.textMuted,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.add, size: 14, color: DiscordColors.cardBg),
              ),
              onPressed: () {
                _showQuickSnippetMenu(context);
              },
            ),

            // Text Input
            Expanded(
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendMessage(),
                style: const TextStyle(
                  color: DiscordColors.textHeader,
                  fontSize: 14,
                ),
                maxLines: 4,
                minLines: 1,
                decoration: InputDecoration(
                  hintText: 'Message #${widget.channel.name}',
                  hintStyle: const TextStyle(
                    color: DiscordColors.textMuted,
                    fontSize: 14,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),

            // Emoji / Action Icons
            IconButton(
              tooltip: 'Insert Emoji',
              icon: const Icon(Icons.emoji_emotions_rounded, color: DiscordColors.textMuted, size: 20),
              onPressed: () {
                _controller.text = '${_controller.text} 👋';
              },
            ),

            // Send Button
            IconButton(
              tooltip: 'Send Message (Enter)',
              icon: Icon(
                Icons.send_rounded,
                color: _canSend ? DiscordColors.blurple : DiscordColors.textMuted,
                size: 20,
              ),
              onPressed: _canSend ? _sendMessage : null,
            ),
          ],
        ),
      ),
    );
  }

  void _showQuickSnippetMenu(BuildContext context) {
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
                  leading: const Icon(Icons.code_rounded, color: DiscordColors.blurple),
                  title: const Text('Insert Code Snippet', style: TextStyle(color: DiscordColors.textHeader)),
                  subtitle: const Text('Formats code with Markdown syntax', style: TextStyle(color: DiscordColors.textMuted)),
                  onTap: () {
                    Navigator.pop(context);
                    _controller.text = '```dart\n// Flutter Riverpod DI\nvoid main() => runApp(const ProviderScope(child: ChatApp()));\n```';
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.celebration_rounded, color: DiscordColors.green),
                  title: const Text('Say Hello to Channel', style: TextStyle(color: DiscordColors.textHeader)),
                  onTap: () {
                    Navigator.pop(context);
                    _controller.text = 'Hello everyone in #${widget.channel.name}! Testing the STOMP live connection 🚀';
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
