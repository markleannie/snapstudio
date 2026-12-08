import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/studio_theme.dart';
import '../features/booth/presentation/booth_screen.dart';
import '../features/booth/presentation/capture_screen.dart';
import '../features/editor/presentation/editor_screen.dart';
import '../features/gallery/presentation/gallery_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../shared/widgets/studio_shell.dart';

final _router = GoRouter(
  initialLocation: '/',
  routes: [
    ShellRoute(
      builder: (context, state, child) => StudioShell(child: child),
      routes: [
        GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
        GoRoute(
          path: '/booth',
          builder: (context, state) => const BoothScreen(),
        ),
        GoRoute(
          path: '/gallery',
          builder: (context, state) => const GalleryScreen(),
        ),
        GoRoute(
          path: '/settings',
          builder: (context, state) => const SettingsScreen(),
        ),
      ],
    ),
    GoRoute(
      path: '/capture',
      builder: (context, state) => const CaptureScreen(),
    ),
    GoRoute(path: '/edit', builder: (context, state) => const EditorScreen()),
  ],
);

class SnapStudioApp extends StatelessWidget {
  const SnapStudioApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'SNAPSTUDIO',
    debugShowCheckedModeBanner: false,
    theme: StudioTheme.light,
    routerConfig: _router,
  );
}
