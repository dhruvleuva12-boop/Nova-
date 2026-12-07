import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../services/chat_service.dart';
import '../../services/settings_service.dart';
import '../../widgets/message_bubble.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  int _lastCount = 0;

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toBottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      });

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatService>();
    final name = context.watch<SettingsService>().assistantName;
    if (chat.messages.length != _lastCount || chat.sending) {
      _lastCount = chat.messages.length;
      _toBottom();
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(name),
        actions: [
          IconButton(tooltip: 'New conversation', icon: const Icon(Icons.add_comment_outlined), onPressed: chat.newConversation),
          Builder(builder: (ctx) => IconButton(tooltip: 'History', icon: const Icon(Icons.history), onPressed: () {
                chat.loadRecent();
                Scaffold.of(ctx).openEndDrawer();
              })),
        ],
      ),
      endDrawer: Drawer(
        child: SafeArea(
          child: ListView(children: [
            const ListTile(title: Text('Conversations', style: TextStyle(fontWeight: FontWeight.w700))),
            if (chat.recent.isEmpty) const ListTile(title: Text('Nothing here yet')),
            for (final c in chat.recent)
              ListTile(
                title: Text(c.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                selected: c.id == chat.conversationId,
                onTap: () {
                  chat.open(c.id);
                  Navigator.pop(context);
                },
                trailing: IconButton(
                  tooltip: 'Delete conversation',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (d) => AlertDialog(
                        title: const Text('Delete conversation?'),
                        content: const Text('This permanently deletes the conversation and its messages.'),
                        actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Delete'))],
                      ),
                    );
                    if (ok == true) chat.delete(c.id);
                  },
                ),
              ),
          ]),
        ),
      ),
      body: Column(children: [
        Expanded(
          child: chat.messages.isEmpty
              ? Center(child: Text('Say hello to $name 👋', style: TextStyle(color: Colors.white.withValues(alpha: 0.6))))
              : ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.all(16),
                  itemCount: chat.messages.length + (chat.sending ? 1 : 0),
                  itemBuilder: (_, i) => i == chat.messages.length ? const _Typing() : MessageBubble(message: chat.messages[i]),
                ),
        ),
        if (chat.error != null)
          Container(
            width: double.infinity,
            color: NovaColors.danger.withValues(alpha: 0.15),
            padding: const EdgeInsets.all(10),
            child: Text(chat.error!, style: const TextStyle(color: NovaColors.danger)),
          ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
            child: TextField(
              controller: _text,
              minLines: 1,
              maxLines: 5,
              maxLength: 4000,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(chat),
              decoration: InputDecoration(
                hintText: 'Message $name',
                counterText: '',
                suffixIcon: IconButton(tooltip: 'Send', icon: const Icon(Icons.arrow_upward_rounded), onPressed: chat.sending ? null : () => _send(chat)),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  void _send(ChatService chat) {
    final t = _text.text;
    _text.clear();
    chat.send(t);
  }
}

class _Typing extends StatefulWidget {
  const _Typing();
  @override
  State<_Typing> createState() => _TypingState();
}

class _TypingState extends State<_Typing> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(color: NovaColors.card, borderRadius: BorderRadius.circular(18)),
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, __) => Row(mainAxisSize: MainAxisSize.min, children: [
              for (var i = 0; i < 3; i++)
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  width: 7, height: 7,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: NovaColors.blue.withValues(alpha: 0.3 + 0.7 * ((_c.value * 3 - i).clamp(0, 1)))),
                ),
            ]),
          ),
        ),
      );
}
