import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../navigation/shell_controller.dart';
import '../../services/chat_service.dart';
import '../../services/settings_service.dart';
import '../../services/voice_service.dart';
import '../../widgets/ai_orb.dart';
import '../../widgets/glass_card.dart';

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

OrbMode orbFor(VoicePhase p) => switch (p) {
      VoicePhase.idle => OrbMode.idle,
      VoicePhase.connecting => OrbMode.connecting,
      VoicePhase.listening => OrbMode.listening,
      VoicePhase.thinking => OrbMode.thinking,
      VoicePhase.speaking => OrbMode.speaking,
      VoicePhase.error => OrbMode.error,
    };

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _text = TextEditingController();
  late final Timer _clock;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 20), (_) => setState(() => _now = DateTime.now()));
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<ChatService>().loadRecent());
  }

  @override
  void dispose() {
    _clock.cancel();
    _text.dispose();
    super.dispose();
  }

  String get _greeting {
    final h = _now.hour;
    return h < 12 ? 'Good morning' : h < 17 ? 'Good afternoon' : 'Good evening';
  }

  void _submit() {
    final t = _text.text.trim();
    if (t.isEmpty) return;
    context.read<ChatService>().send(t);
    _text.clear();
    FocusScope.of(context).unfocus();
    context.read<ShellController>().go(ShellController.chat);
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final voice = context.watch<VoiceService>();
    final chat = context.watch<ChatService>();
    final shell = context.read<ShellController>();
    final time = TimeOfDay.fromDateTime(_now).format(context);
    final date = '${_days[_now.weekday - 1]}, ${_now.day} ${_months[_now.month - 1]}';

    return Container(
      decoration: const BoxDecoration(gradient: LinearGradient(colors: [NovaColors.bg, NovaColors.navy], begin: Alignment.topCenter, end: Alignment.bottomCenter)),
      child: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
          Row(children: [
            Expanded(child: Text('$date · $time', style: TextStyle(color: Colors.white.withValues(alpha: 0.65)))),
            IconButton(tooltip: 'Tools', icon: const Icon(Icons.apps), onPressed: () => shell.go(ShellController.tools)),
            IconButton(tooltip: 'Settings', icon: const Icon(Icons.settings_outlined), onPressed: () => shell.go(ShellController.profile)),
          ]),
          Center(child: AiOrb(mode: orbFor(voice.phase), level: voice.level, size: 200)),
          Center(child: Text('$_greeting', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600))),
          Center(child: Text(settings.assistantName, style: TextStyle(letterSpacing: 4, color: Colors.white.withValues(alpha: 0.6)))),
          const SizedBox(height: 6),
          Center(child: Text(_statusLabel(voice), style: TextStyle(color: voice.phase == VoicePhase.error ? NovaColors.danger : NovaColors.blue))),
          const SizedBox(height: 18),
          Center(
            child: GestureDetector(
              onTap: () => shell.go(ShellController.voice),
              child: Semantics(
                button: true, label: 'Open voice assistant',
                child: Container(
                  width: 84, height: 84,
                  decoration: const BoxDecoration(shape: BoxShape.circle, gradient: NovaColors.gradient, boxShadow: [BoxShadow(color: NovaColors.purple, blurRadius: 24, spreadRadius: -4)]),
                  child: const Icon(Icons.mic, size: 38),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _text,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(hintText: 'Ask ${settings.assistantName} anything…', suffixIcon: IconButton(tooltip: 'Send', icon: const Icon(Icons.arrow_upward_rounded), onPressed: _submit)),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 92,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              _Quick(Icons.chat_bubble_outline, 'New chat', () {
                chat.newConversation();
                shell.go(ShellController.chat);
              }),
              _Quick(Icons.graphic_eq, 'Talk', () => shell.go(ShellController.voice)),
              _Quick(Icons.calculate_outlined, 'Calculator', () => shell.go(ShellController.tools)),
              _Quick(Icons.tune, 'Settings', () => shell.go(ShellController.profile)),
            ]),
          ),
          const SizedBox(height: 20),
          const Text('Recent conversations', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          if (chat.recent.isEmpty)
            Text('No conversations yet.', style: TextStyle(color: Colors.white.withValues(alpha: 0.5)))
          else
            for (final c in chat.recent.take(4))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: GlassCard(
                  onTap: () async {
                    await chat.open(c.id);
                    shell.go(ShellController.chat);
                  },
                  child: Row(children: [const Icon(Icons.history, size: 20), const SizedBox(width: 12), Expanded(child: Text(c.title, maxLines: 1, overflow: TextOverflow.ellipsis))]),
                ),
              ),
        ]),
      ),
    );
  }

  String _statusLabel(VoiceService v) => switch (v.phase) {
        VoicePhase.idle => 'Tap the mic to talk',
        VoicePhase.connecting => 'Connecting…',
        VoicePhase.listening => 'Listening',
        VoicePhase.thinking => 'Thinking',
        VoicePhase.speaking => 'Speaking',
        VoicePhase.error => v.error ?? 'Voice error',
      };
}

class _Quick extends StatelessWidget {
  const _Quick(this.icon, this.label, this.onTap);
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 10),
        child: SizedBox(width: 104, child: GlassCard(onTap: onTap, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(icon, color: NovaColors.blue), const SizedBox(height: 8), Text(label, style: const TextStyle(fontSize: 12.5))]))),
      );
}
