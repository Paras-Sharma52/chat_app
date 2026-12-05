import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/discord_theme.dart';
import '../widgets/channel_sidebar.dart';
import '../widgets/chat_area.dart';
import '../widgets/member_sidebar.dart';
import '../widgets/server_rail.dart';

class DiscordMainScreen extends ConsumerStatefulWidget {
  const DiscordMainScreen({super.key});

  @override
  ConsumerState<DiscordMainScreen> createState() => _DiscordMainScreenState();
}

class _DiscordMainScreenState extends ConsumerState<DiscordMainScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _isMemberSidebarOpen = true;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 900;

        if (isDesktop) {
          // Desktop / Web full multi-pane Discord layout
          return Scaffold(
            backgroundColor: DiscordColors.background,
            body: Row(
              children: [
                // 1. Server Rail (72px)
                const ServerRail(),

                // 2. Channel Sidebar (240px)
                const ChannelSidebar(),

                // 3. Center Chat Area (Expanded)
                Expanded(
                  child: ChatArea(
                    isMemberSidebarOpen: _isMemberSidebarOpen,
                    onToggleMemberSidebar: () {
                      setState(() => _isMemberSidebarOpen = !_isMemberSidebarOpen);
                    },
                  ),
                ),

                // 4. Right Member Sidebar (240px, collapsible)
                if (_isMemberSidebarOpen) const MemberSidebar(),
              ],
            ),
          );
        } else {
          // Mobile & Tablet adaptive layout
          return Scaffold(
            key: _scaffoldKey,
            backgroundColor: DiscordColors.background,
            drawer: const Drawer(
              child: Row(
                children: [
                  ServerRail(),
                  Expanded(child: ChannelSidebar()),
                ],
              ),
            ),
            endDrawer: const Drawer(
              child: MemberSidebar(),
            ),
            body: SafeArea(
              child: ChatArea(
                isMemberSidebarOpen: false,
                onOpenDrawer: () => _scaffoldKey.currentState?.openDrawer(),
                onToggleMemberSidebar: () {
                  _scaffoldKey.currentState?.openEndDrawer();
                },
              ),
            ),
          );
        }
      },
    );
  }
}
