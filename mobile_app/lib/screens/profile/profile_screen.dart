import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../../core/config/app_config.dart';
import '../../core/errors/app_exception.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../services/auth_service.dart';
import '../../services/settings_service.dart';

const _voices = ['marin', 'cedar', 'alloy', 'ash', 'ballad', 'coral', 'echo', 'sage', 'shimmer', 'verse'];
const _languages = {'en': 'English', 'hi': 'हिन्दी (Hindi)', 'gu': 'ગુજરાતી (Gujarati)'};

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final _url = TextEditingController(text: context.read<SettingsService>().baseUrl);
  late final _name = TextEditingController(text: context.read<SettingsService>().assistantName);
  late final _persona = TextEditingController(text: context.read<SettingsService>().personality);
  String? _conn;
  bool _connOk = false;
  PermissionStatus? _mic;

  @override
  void initState() {
    super.initState();
    Permission.microphone.status.then((s) {
      if (mounted) setState(() => _mic = s);
    });
  }

  @override
  void dispose() {
    _url.dispose();
    _name.dispose();
    _persona.dispose();
    super.dispose();
  }

  Future<void> _test() async {
    final s = context.read<SettingsService>();
    await s.setBaseUrl(_url.text);
    setState(() { _conn = 'Testing…'; _connOk = false; });
    try {
      final api = context.read<ApiClient>();
      final r = await api.get('/health');
      setState(() { _conn = r['status'] == 'ok' ? 'Connected to ${api.baseUrl}' : 'Unexpected response'; _connOk = r['status'] == 'ok'; });
    } on AppException catch (e) {
      setState(() { _conn = e.message; _connOk = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    final auth = context.watch<AuthService>();
    return Scaffold(
      appBar: AppBar(title: const Text('Profile & settings')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        ListTile(leading: const Icon(Icons.account_circle_outlined), title: Text(auth.user?.email ?? 'Signed in'), subtitle: const Text('Account')),
        const Divider(),
        const _H('Assistant'),
        TextField(controller: _name, decoration: const InputDecoration(labelText: 'Assistant name'), onSubmitted: s.setAssistantName, onEditingComplete: () => s.setAssistantName(_name.text)),
        const SizedBox(height: 12),
        TextField(controller: _persona, maxLength: 500, maxLines: 3, decoration: const InputDecoration(labelText: 'Personality (optional)'), onEditingComplete: () => s.setPersonality(_persona.text)),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(initialValue: _voices.contains(s.voice) ? s.voice : _voices.first, decoration: const InputDecoration(labelText: 'Voice'), items: [for (final v in _voices) DropdownMenuItem(value: v, child: Text(v))], onChanged: (v) => v == null ? null : s.setVoice(v)),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(initialValue: s.language, decoration: const InputDecoration(labelText: 'Language'), items: [for (final e in _languages.entries) DropdownMenuItem(value: e.key, child: Text(e.value))], onChanged: (v) => v == null ? null : s.setLanguage(v)),
        SwitchListTile(title: const Text('Dark mode'), value: s.themeMode == ThemeMode.dark, onChanged: s.setDark),
        const Divider(),
        const _H('Permissions'),
        ListTile(
          leading: const Icon(Icons.mic_none),
          title: const Text('Microphone'),
          subtitle: Text(_mic?.isGranted == true ? 'Allowed' : 'Not allowed'),
          trailing: TextButton(onPressed: openAppSettings, child: const Text('Open settings')),
        ),
        const ListTile(leading: Icon(Icons.notifications_none), title: Text('Notifications'), subtitle: Text('Not connected yet (needs reminders on the backend)')),
        const Divider(),
        const _H('Backend connection'),
        Wrap(spacing: 8, children: [
          ActionChip(label: const Text('Emulator'), onPressed: () => _url.text = AppConfig.emulatorBaseUrl),
          const ActionChip(label: Text('Physical phone: http://<PC-IP>:8080'), onPressed: null),
        ]),
        const SizedBox(height: 8),
        TextField(controller: _url, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'API base URL')),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: _test, child: const Text('Save & test connection')),
        if (_conn != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_conn!, style: TextStyle(color: _connOk ? NovaColors.ok : NovaColors.danger))),
        const Divider(),
        const _H('Privacy & memory'),
        const ListTile(leading: Icon(Icons.shield_outlined), title: Text('Memory controls'), subtitle: Text('Not connected yet (no memory endpoint)')),
        const SizedBox(height: 8),
        FilledButton.tonalIcon(onPressed: auth.signOut, icon: const Icon(Icons.logout), label: const Text('Log out')),
      ]),
    );
  }
}

class _H extends StatelessWidget {
  const _H(this.t);
  final String t;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.fromLTRB(4, 12, 4, 8), child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700, color: NovaColors.blue)));
}
