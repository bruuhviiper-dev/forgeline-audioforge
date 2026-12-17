import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/common/app_state.dart';
import '../data/audio_job.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/result/result_screen.dart';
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
          builder: (_, _) => const OnboardingScreen(),
        ),
        ShellRoute(
          builder: (_, _, child) => MainShell(child: child),
          routes: [
            GoRoute(path: '/home',     builder: (_, _) => const HomeScreen()),
            GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
          ],
        ),
        GoRoute(
          path: '/editor',
          // Phase 3: replace with EditorScreen(sourcePath)
          builder: (_, s) => _EditorPlaceholder(sourcePath: s.extra as String),
        ),
        GoRoute(
          path: '/result',
          builder: (_, s) => ResultScreen(job: s.extra as AudioJob),
        ),
        GoRoute(
          path: '/paywall',
          builder: (_, _) => const PaywallScreen(),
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
      appBar: AppBar(title: const Text('Editor — Coming in Phase 3')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(sourcePath, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}
