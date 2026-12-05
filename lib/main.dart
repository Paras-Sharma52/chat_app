import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/discord_theme.dart';
import 'ui/screens/discord_main_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const ProviderScope(
      child: DiscordApp(),
    ),
  );
}

class DiscordApp extends StatelessWidget {
  const DiscordApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Discord Community Prototype',
      debugShowCheckedModeBanner: false,
      theme: DiscordTheme.darkTheme,
      home: const DiscordMainScreen(),
    );
  }
}
