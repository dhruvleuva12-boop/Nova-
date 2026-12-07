import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/config/app_config.dart';
import 'core/network/api_client.dart';
import 'core/theme/app_theme.dart';
import 'navigation/app_shell.dart';
import 'navigation/shell_controller.dart';
import 'screens/auth/login_screen.dart';
import 'services/auth_service.dart';
import 'services/chat_service.dart';
import 'services/settings_service.dart';
import 'services/tools_service.dart';
import 'services/voice_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await SettingsService.load();
  if (!AppConfig.hasSupabase) {
    runApp(const _MissingConfigApp());
    return;
  }
  await Supabase.initialize(url: AppConfig.supabaseUrl, anonKey: AppConfig.supabaseAnonKey);
  runApp(NovaApp(settings: settings));
}

class NovaApp extends StatelessWidget {
  const NovaApp({super.key, required this.settings});
  final SettingsService settings;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider(create: (_) => AuthService()),
        ProxyProvider2<SettingsService, AuthService, ApiClient>(
          update: (_, s, a, __) => ApiClient(baseUrl: () => s.baseUrl, token: () => a.accessToken),
        ),
        ProxyProvider<ApiClient, ToolsService>(update: (_, api, __) => ToolsService(api)),
        ChangeNotifierProvider(create: (c) => ChatService(c.read<ApiClient>(), c.read<SettingsService>())),
        ChangeNotifierProvider(create: (c) => VoiceService(c.read<ApiClient>(), c.read<SettingsService>())),
        ChangeNotifierProvider(create: (_) => ShellController()),
      ],
      child: Consumer2<SettingsService, AuthService>(
        builder: (_, s, auth, __) => MaterialApp(
          title: s.assistantName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: s.themeMode,
          home: auth.signedIn ? const AppShell() : const LoginScreen(),
        ),
      ),
    );
  }
}

class _MissingConfigApp extends StatelessWidget {
  const _MissingConfigApp();
  @override
  Widget build(BuildContext context) => MaterialApp(
        theme: AppTheme.dark(),
        home: const Scaffold(
          body: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Missing configuration.\n\nRun with:\nflutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      );
}
