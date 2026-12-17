import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/common/app_state.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/paywall/paywall_screen.dart';
import '../shared/main_shell.dart';

class AppRouter {
  static GoRouter build(AppState appState) {
    return GoRouter(
      initialLocation: '/home',
      redirect: (ctx, state) {
        if (!appState.onboardingDone &&
            !state.matchedLocation.startsWith('/onboarding')) {
          return '/onboarding';
        }
        return null;
      },
      routes: [
        GoRoute(
          path: '/onboarding',
          builder: (_, __) => const OnboardingScreen(),
        ),
        ShellRoute(
          builder: (_, __, child) => MainShell(child: child),
          routes: [
            GoRoute(path: '/home',     builder: (_, __) => const HomeScreen()),
            GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
          ],
        ),
        GoRoute(
          path: '/editor',
          // Phase 3: replace _EditorPlaceholder with EditorScreen
          builder: (_, s) => _EditorPlaceholder(sourcePath: s.extra as String),
        ),
        GoRoute(
          path: '/paywall',
          builder: (_, __) => const PaywallScreen(),
        ),
      ],
    );
  }
}

class _EditorPlaceholder extends StatelessWidget {
  final String sourcePath;
  const _EditorPlaceholder({required this.sourcePath});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Editor')),
      body: Center(child: Text(sourcePath)),
    );
  }
}
