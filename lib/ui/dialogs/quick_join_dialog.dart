import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/discord_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/channel_provider.dart';

class QuickJoinDialog extends ConsumerStatefulWidget {
  const QuickJoinDialog({super.key});

  @override
  ConsumerState<QuickJoinDialog> createState() => _QuickJoinDialogState();
}

class _QuickJoinDialogState extends ConsumerState<QuickJoinDialog> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Quick Join fields
  final _nameController = TextEditingController(text: 'Rohit');
  String? _selectedChannelId;

  // Login fields
  final _loginUsernameController = TextEditingController();
  final _loginPasswordController = TextEditingController();

  // Register fields
  final _regUsernameController = TextEditingController();
  final _regPasswordController = TextEditingController();
  final _regFullNameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nameController.dispose();
    _loginUsernameController.dispose();
    _loginPasswordController.dispose();
    _regUsernameController.dispose();
    _regPasswordController.dispose();
    _regFullNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final channels = ref.watch(channelsProvider).channels;

    return Dialog(
      backgroundColor: DiscordColors.cardBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 420,
        constraints: const BoxConstraints(maxHeight: 520),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: DiscordColors.blurple,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.flash_on_rounded, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Welcome to Discord',
                        style: TextStyle(
                          color: DiscordColors.textHeader,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      Text(
                        'Fast Onboarding & Authentication',
                        style: TextStyle(color: DiscordColors.textMuted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: DiscordColors.textMuted),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Tab Bar
            TabBar(
              controller: _tabController,
              indicatorColor: DiscordColors.blurple,
              labelColor: DiscordColors.textHeader,
              unselectedLabelColor: DiscordColors.textMuted,
              tabs: const [
                Tab(text: 'Quick Join'),
                Tab(text: 'Login'),
                Tab(text: 'Register'),
              ],
            ),

            const SizedBox(height: 16),

            // Tab Views
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // Tab 1: Quick Join
                  _buildQuickJoinTab(authState, channels),

                  // Tab 2: Login
                  _buildLoginTab(authState),

                  // Tab 3: Register
                  _buildRegisterTab(authState),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickJoinTab(AuthState authState, List<dynamic> channels) {
    return ListView(
      children: [
        const Text(
          'DISPLAY NAME',
          style: TextStyle(
            color: DiscordColors.textMuted,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _nameController,
          style: const TextStyle(color: DiscordColors.textHeader),
          decoration: InputDecoration(
            filled: true,
            fillColor: DiscordColors.chatInput,
            hintText: 'Enter your name (e.g. Rohit)',
            hintStyle: const TextStyle(color: DiscordColors.textMuted),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          ),
        ),
        const SizedBox(height: 14),

        const Text(
          'AUTO-JOIN CHANNEL (OPTIONAL)',
          style: TextStyle(
            color: DiscordColors.textMuted,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: DiscordColors.chatInput,
            borderRadius: BorderRadius.circular(6),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              dropdownColor: DiscordColors.chatInput,
              value: _selectedChannelId,
              hint: const Text('Default Channel (#general)', style: TextStyle(color: DiscordColors.textMuted, fontSize: 13)),
              items: [
                for (final ch in channels)
                  DropdownMenuItem(
                    value: ch.id as String,
                    child: Text(
                      '${ch.isVoice ? '🔊' : '#'} ${ch.name}',
                      style: const TextStyle(color: DiscordColors.textHeader, fontSize: 13),
                    ),
                  ),
              ],
              onChanged: (val) {
                setState(() => _selectedChannelId = val);
              },
            ),
          ),
        ),
        const SizedBox(height: 14),

        const Text(
          'Generates unique Discord UID + discriminator tag (e.g. Rohit#4182), JWT token, and assigns you to a channel.',
          style: TextStyle(color: DiscordColors.textMuted, fontSize: 11),
        ),
        const SizedBox(height: 16),

        if (authState.error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              authState.error!,
              style: const TextStyle(color: DiscordColors.red, fontSize: 12),
            ),
          ),

        SizedBox(
          height: 44,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: DiscordColors.blurple,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
            onPressed: authState.isLoading
                ? null
                : () async {
                    final name = _nameController.text.trim();
                    if (name.isEmpty) return;
                    final ok = await ref.read(authProvider.notifier).quickJoin(
                          name,
                          channelId: _selectedChannelId,
                        );
                    if (ok && mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Joined as ${ref.read(authProvider).user?.username}!'),
                          backgroundColor: DiscordColors.green,
                        ),
                      );
                    }
                  },
            child: authState.isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                  )
                : const Text(
                    'Quick Join Community',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoginTab(AuthState authState) {
    return ListView(
      children: [
        const Text(
          'USERNAME',
          style: TextStyle(color: DiscordColors.textMuted, fontSize: 11, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _loginUsernameController,
          style: const TextStyle(color: DiscordColors.textHeader),
          decoration: InputDecoration(
            filled: true,
            fillColor: DiscordColors.chatInput,
            hintText: 'Enter username',
            hintStyle: const TextStyle(color: DiscordColors.textMuted),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'PASSWORD',
          style: TextStyle(color: DiscordColors.textMuted, fontSize: 11, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _loginPasswordController,
          obscureText: true,
          style: const TextStyle(color: DiscordColors.textHeader),
          decoration: InputDecoration(
            filled: true,
            fillColor: DiscordColors.chatInput,
            hintText: 'Enter password',
            hintStyle: const TextStyle(color: DiscordColors.textMuted),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 44,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: DiscordColors.blurple,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
            onPressed: () async {
              final ok = await ref.read(authProvider.notifier).login(
                    _loginUsernameController.text.trim(),
                    _loginPasswordController.text.trim(),
                  );
              if (ok && mounted) {
                Navigator.pop(context);
              }
            },
            child: const Text('Log In', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  Widget _buildRegisterTab(AuthState authState) {
    return ListView(
      children: [
        const Text(
          'FULL NAME',
          style: TextStyle(color: DiscordColors.textMuted, fontSize: 11, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _regFullNameController,
          style: const TextStyle(color: DiscordColors.textHeader),
          decoration: InputDecoration(
            filled: true,
            fillColor: DiscordColors.chatInput,
            hintText: 'e.g. Rohit Sharma',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'USERNAME',
          style: TextStyle(color: DiscordColors.textMuted, fontSize: 11, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _regUsernameController,
          style: const TextStyle(color: DiscordColors.textHeader),
          decoration: InputDecoration(
            filled: true,
            fillColor: DiscordColors.chatInput,
            hintText: 'Choose a username',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'PASSWORD',
          style: TextStyle(color: DiscordColors.textMuted, fontSize: 11, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _regPasswordController,
          obscureText: true,
          style: const TextStyle(color: DiscordColors.textHeader),
          decoration: InputDecoration(
            filled: true,
            fillColor: DiscordColors.chatInput,
            hintText: 'Choose a password',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 44,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: DiscordColors.blurple,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
            onPressed: () async {
              final ok = await ref.read(authProvider.notifier).register(
                    _regUsernameController.text.trim(),
                    _regPasswordController.text.trim(),
                    fullName: _regFullNameController.text.trim(),
                  );
              if (ok && mounted) {
                Navigator.pop(context);
              }
            },
            child: const Text('Create Account', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }
}
