import 'package:flutter/material.dart';

class DiscordColors {
  // Base Discord dark surfaces
  static const Color background = Color(0xFF313338); // Chat background
  static const Color sidebar = Color(0xFF2B2D31);    // Channels sidebar
  static const Color serverRail = Color(0xFF1E1F22);  // Leftmost servers rail
  static const Color chatInput = Color(0xFF383A40);   // Input field background
  static const Color memberSidebar = Color(0xFF2B2D31);

  // States & Hovers
  static const Color channelHover = Color(0xFF35373C);
  static const Color channelActive = Color(0xFF404249);
  static const Color itemHover = Color(0x1FFFFFFF);

  // Discord Brand Accents
  static const Color blurple = Color(0xFF5865F2);
  static const Color blurpleHover = Color(0xFF4752C4);
  static const Color green = Color(0xFF23A55A);      // Online status
  static const Color yellow = Color(0xFFF0B232);     // Idle status
  static const Color red = Color(0xFFDA373C);        // DND / delete / danger

  // Typography Colors
  static const Color textNormal = Color(0xFFDBDEE1); // Body text
  static const Color textMuted = Color(0xFF949BA4);  // Placeholders / channels
  static const Color textHeader = Color(0xFFF2F3F5); // Headings / active items
  static const Color divider = Color(0xFF35363C);
  static const Color cardBg = Color(0xFF232428);
}

class DiscordTheme {
  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: DiscordColors.background,
      primaryColor: DiscordColors.blurple,
      canvasColor: DiscordColors.sidebar,
      dividerColor: DiscordColors.divider,
      colorScheme: const ColorScheme.dark(
        primary: DiscordColors.blurple,
        surface: DiscordColors.sidebar,
        onSurface: DiscordColors.textNormal,
        error: DiscordColors.red,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: DiscordColors.sidebar,
        elevation: 1,
        titleTextStyle: TextStyle(
          color: DiscordColors.textHeader,
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          color: DiscordColors.textHeader,
          fontWeight: FontWeight.bold,
          fontSize: 20,
        ),
        titleMedium: TextStyle(
          color: DiscordColors.textHeader,
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
        bodyLarge: TextStyle(
          color: DiscordColors.textNormal,
          fontSize: 14,
        ),
        bodyMedium: TextStyle(
          color: DiscordColors.textMuted,
          fontSize: 13,
        ),
      ),
    );
  }
}
