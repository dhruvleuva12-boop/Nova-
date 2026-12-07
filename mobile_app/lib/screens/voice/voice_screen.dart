import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../services/settings_service.dart';
import '../../services/voice_service.dart';
import '../../widgets/ai_orb.dart';
import '../home/home_screen.dart' show orbFor;
import '../../widgets/waveform.dart';

class VoiceScreen extends StatelessWidget {
  const VoiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final v = context.watch<VoiceService>();
    final name = context.watch<SettingsService>().assistantName;
    final (label, color) = switch (v.phase) {
      VoicePhase.idle => ('Ready', Colors.white54),
      VoicePhase.connecting => ('Connecting…', NovaColors.blue),
      VoicePhase.listening => (v.muted ? 'Muted' : 'Listening', NovaColors.ok),
      VoicePhase.thinking => ('Thinking…', NovaColors.purple),
      VoicePhase.speaking => ('Speaking', NovaColors.blue),
      VoicePhase.error => ('Disconnected', NovaColors.danger),
    };

    return Container(
      decoration: const BoxDecoration(gradient: LinearGradient(colors: [NovaColors.bg, NovaColors.navy], begin: Alignment.topCenter, end: Alignment.bottomCenter)),
      child: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Row(children: [
              Text(name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
              const Spacer(),
              Icon(Icons.circle, size: 10, color: color),
              const SizedBox(width: 6),
              Text(label, style: TextStyle(color: color)),
            ]),
          ),
          const SizedBox(height: 12),
          AiOrb(mode: orbFor(v.phase), level: v.level, size: 240),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 24), child: Waveform(levels: v.levels)),
          const SizedBox(height: 8),
          if (v.error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Column(children: [
                Text(v.error!, textAlign: TextAlign.center, style: const TextStyle(color: NovaColors.danger)),
                if (v.error!.contains('permanently')) TextButton(onPressed: openAppSettings, child: const Text('Open app settings')),
              ]),
            ),
          Expanded(
            child: ListView(
              reverse: false,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              children: [
                for (final l in v.lines)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(l.text, textAlign: l.fromUser ? TextAlign.right : TextAlign.left, style: TextStyle(color: l.fromUser ? NovaColors.blue : Colors.white, fontSize: 15)),
                  ),
                if (v.liveAi.isNotEmpty) Text(v.liveAi, style: const TextStyle(color: Colors.white70, fontSize: 15)),
                if (v.lines.isEmpty && v.liveAi.isEmpty && v.phase == VoicePhase.listening)
                  Center(child: Text('Speak now. Your words appear here if transcription is enabled on the backend.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withValues(alpha: 0.4)))),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: v.active || v.phase == VoicePhase.connecting
                ? Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    _RoundButton(icon: v.muted ? Icons.mic_off : Icons.mic, label: v.muted ? 'Unmute' : 'Mute', onTap: () {
                      HapticFeedback.mediumImpact();
                      v.toggleMute();
                    }),
                    const SizedBox(width: 28),
                    _RoundButton(icon: Icons.call_end, label: 'End conversation', color: NovaColors.danger, onTap: () {
                      HapticFeedback.mediumImpact();
                      v.stop();
                    }),
                  ])
                : FilledButton.icon(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      v.start();
                    },
                    icon: Icon(v.phase == VoicePhase.error ? Icons.refresh : Icons.mic),
                    label: Text(v.phase == VoicePhase.error ? 'Reconnect' : 'Start conversation'),
                    style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16)),
                  ),
          ),
        ]),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.label, required this.onTap, this.color});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: InkResponse(
          onTap: onTap,
          child: Container(
            width: 68, height: 68,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color ?? Colors.white.withValues(alpha: 0.12)),
            child: Icon(icon, size: 30),
          ),
        ),
      );
}
