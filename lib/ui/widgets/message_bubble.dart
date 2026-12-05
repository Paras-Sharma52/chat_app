import 'package:flutter/material.dart';
import '../../core/theme/discord_theme.dart';
import '../../models/message_model.dart';

class MessageBubble extends StatefulWidget {
  final MessageModel message;
  final bool isConsecutive;

  const MessageBubble({
    super.key,
    required this.message,
    this.isConsecutive = false,
  });

  @override
  State<MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MessageBubble> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final msg = widget.message;
    final isBot = msg.senderName.toLowerCase().contains('bot');

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: Container(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: widget.isConsecutive ? 2 : 8,
          bottom: 2,
        ),
        color: _isHovered ? DiscordColors.channelHover.withValues(alpha: 0.5) : Colors.transparent,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Avatar or spacing
            if (!widget.isConsecutive)
              CircleAvatar(
                radius: 19,
                backgroundColor: _getAvatarColor(msg.senderName),
                child: Text(
                  msg.senderName.isNotEmpty ? msg.senderName[0].toUpperCase() : '?',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              )
            else
              const SizedBox(width: 38),

            const SizedBox(width: 14),

            // Message Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!widget.isConsecutive)
                    Row(
                      children: [
                        Text(
                          msg.senderName,
                          style: TextStyle(
                            color: isBot ? DiscordColors.blurple : DiscordColors.textHeader,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        if (isBot) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                            decoration: BoxDecoration(
                              color: DiscordColors.blurple,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'APP',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(width: 8),
                        Text(
                          msg.formattedDate,
                          style: const TextStyle(
                            color: DiscordColors.textMuted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 2),

                  // Message Body (With code block styling if contains backticks)
                  _buildMessageText(msg.content),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageText(String text) {
    if (text.startsWith('```') && text.endsWith('```')) {
      final code = text.replaceAll('```dart', '').replaceAll('```', '').trim();
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: DiscordColors.cardBg,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: DiscordColors.divider),
        ),
        child: SelectableText(
          code,
          style: const TextStyle(
            fontFamily: 'monospace',
            color: DiscordColors.textNormal,
            fontSize: 13,
          ),
        ),
      );
    }

    return SelectableText(
      text,
      style: const TextStyle(
        color: DiscordColors.textNormal,
        fontSize: 14,
        height: 1.35,
      ),
    );
  }

  Color _getAvatarColor(String name) {
    final colors = [
      DiscordColors.blurple,
      const Color(0xFFE91E63),
      const Color(0xFF9C27B0),
      const Color(0xFF009688),
      const Color(0xFFFF9800),
      const Color(0xFF4CAF50),
    ];
    final hash = name.codeUnits.fold(0, (prev, elem) => prev + elem);
    return colors[hash % colors.length];
  }
}
