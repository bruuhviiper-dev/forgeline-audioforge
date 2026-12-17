import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'core/common/app_state.dart';
import 'core/billing/purchase_service.dart';
import 'core/theme/app_theme.dart';
import 'navigation/app_router.dart';
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final appState = AppState();
  await appState.init();
  await NotificationService.init();
  runApp(AudioForgeApp(appState: appState));
}

class AudioForgeApp extends StatefulWidget {
  final AppState appState;
  const AudioForgeApp({super.key, required this.appState});

  @override
  State<AudioForgeApp> createState() => _AudioForgeAppState();
}

class _AudioForgeAppState extends State<AudioForgeApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = AppRouter.build(widget.appState);
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: widget.appState),
        ChangeNotifierProvider(create: (_) => PurchaseService()..init()),
      ],
      child: Consumer<AppState>(
        builder: (_, state, _) => MaterialApp.router(
          title: 'AudioForge',
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: state.themeMode,
          routerConfig: _router,
          debugShowCheckedModeBanner: false,
        ),
      ),
    );
  }
}
