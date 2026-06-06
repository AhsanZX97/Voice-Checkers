import 'package:flutter/material.dart';
import 'package:voice_checkers/core/routing/router.dart';
import 'package:voice_checkers/core/theme/app_theme.dart';

/// Root widget: wires up routing and theming.
class VoiceCheckersApp extends StatelessWidget {
  const VoiceCheckersApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Voice Checkers',
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: ThemeMode.system,
      routerConfig: appRouter,
      debugShowCheckedModeBanner: false,
    );
  }
}
