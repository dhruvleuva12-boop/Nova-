import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/errors/app_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../services/tools_service.dart';
import '../../widgets/glass_card.dart';
import '../memory/memory_screen.dart';

/// Only tools that exist on the backend are live. The rest say so honestly.
class ToolsScreen extends StatefulWidget {
  const ToolsScreen({super.key});
  @override
  State<ToolsScreen> createState() => _ToolsScreenState();
}

class _ToolsScreenState extends State<ToolsScreen> {
  Future<List<ToolInfo>>? _tools;

  @override
  void initState() {
    super.initState();
    _tools = context.read<ToolsService>().list();
  }

  static const _notConnected = <(IconData, String, String)>[
    (Icons.search, 'Web search', 'No /search endpoint on the backend yet.'),
    (Icons.newspaper, 'News search', 'No /search endpoint on the backend yet.'),
    (Icons.sticky_note_2_outlined, 'Notes', 'No /notes endpoint on the backend yet.'),
    (Icons.alarm, 'Reminders', 'No /reminders endpoint on the backend yet.'),
    (Icons.wb_sunny_outlined, 'Weather', 'No weather tool on the backend yet.'),
    (Icons.translate, 'Translation', 'No translate tool on the backend yet.'),
    (Icons.picture_as_pdf_outlined, 'PDF reader', 'No /files endpoint on the backend yet.'),
    (Icons.image_outlined, 'Image AI', 'No image endpoint on the backend yet.'),
    (Icons.code, 'Coding assistant', 'Ask in Chat; there is no dedicated endpoint.'),
    (Icons.description_outlined, 'Document assistant', 'No /files endpoint on the backend yet.'),
    (Icons.event_outlined, 'Calendar', 'Calendar integration is not built on the backend.'),
    (Icons.psychology_outlined, 'Memory', 'No /memory endpoint yet. Tap to see details.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tools')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        GlassCard(
          onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const CalculatorPage())),
          child: const Row(children: [
            Icon(Icons.calculate_outlined, color: NovaColors.blue),
            SizedBox(width: 14),
            Expanded(child: Text('Calculator', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
            Chip(label: Text('Live'), backgroundColor: Color(0x3334D399)),
          ]),
        ),
        const SizedBox(height: 18),
        const Text('Not connected yet', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1.5,
          children: [
            for (final t in _notConnected)
              GlassCard(
                onTap: () {
                  if (t.$2 == 'Memory') {
                    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const MemoryScreen()));
                  } else {
                    showModalBottomSheet<void>(
                      context: context,
                      builder: (_) => Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(t.$2, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        Text('Not connected. ${t.$3}'),
                      ])),
                    );
                  }
                },
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(t.$1, color: Colors.white54),
                  const SizedBox(height: 6),
                  Text(t.$2, style: const TextStyle(color: Colors.white70)),
                  const Text('Not connected', style: TextStyle(fontSize: 11, color: Colors.white38)),
                ]),
              ),
          ],
        ),
        const SizedBox(height: 18),
        const Text('Tools registered on your backend', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        FutureBuilder<List<ToolInfo>>(
          future: _tools,
          builder: (_, s) {
            if (s.connectionState != ConnectionState.done) return const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()));
            if (s.hasError) return Text(s.error is AppException ? (s.error as AppException).message : 'Could not load tools.', style: const TextStyle(color: NovaColors.danger));
            return Column(children: [
              for (final t in s.data!)
                ListTile(
                  dense: true,
                  title: Text(t.name),
                  subtitle: Text(t.description),
                  trailing: Text(t.runsOn == 'device' ? 'phone (not wired yet)' : 'server', style: const TextStyle(fontSize: 11)),
                ),
            ]);
          },
        ),
      ]),
    );
  }
}

class CalculatorPage extends StatefulWidget {
  const CalculatorPage({super.key});
  @override
  State<CalculatorPage> createState() => _CalculatorPageState();
}

class _CalculatorPageState extends State<CalculatorPage> {
  final _c = TextEditingController();
  String? _result;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    setState(() { _busy = true; _error = null; _result = null; });
    try {
      final r = await context.read<ToolsService>().calculate(_c.text);
      setState(() => _result = r.toString());
    } on AppException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Calculator')),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            TextField(controller: _c, autofocus: true, onSubmitted: (_) => _run(), decoration: const InputDecoration(hintText: 'e.g. (2+3)*4, sqrt(16), sin(pi/2)')),
            const SizedBox(height: 14),
            FilledButton(onPressed: _busy ? null : _run, child: _busy ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Calculate')),
            const SizedBox(height: 24),
            if (_result != null) SelectableText(_result!, style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w700)),
            if (_error != null) Text(_error!, style: const TextStyle(color: NovaColors.danger)),
          ]),
        ),
      );
}
