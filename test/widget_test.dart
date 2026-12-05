import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:chat_app/main.dart';
import 'package:chat_app/ui/widgets/server_rail.dart';
import 'package:chat_app/ui/widgets/channel_sidebar.dart';

void main() {
  testWidgets('Discord clone smoke test on desktop layout', (WidgetTester tester) async {
    // Set test screen size to Desktop resolution (1280x800)
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    // Build DiscordApp wrapped in ProviderScope
    await tester.pumpWidget(
      const ProviderScope(
        child: DiscordApp(),
      ),
    );

    // Initial pump and settle
    await tester.pumpAndSettle();

    // Verify ServerRail, ChannelSidebar and active server node render
    expect(find.byType(ServerRail), findsOneWidget);
    expect(find.byType(ChannelSidebar), findsOneWidget);
    expect(find.text('My Machine Server'), findsOneWidget);
  });
}
