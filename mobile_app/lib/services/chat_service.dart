import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/errors/app_exception.dart';
import '../core/network/api_client.dart';
import '../models/chat_models.dart';
import 'settings_service.dart';

/// Chat uses the backend: POST /api/v1/ai/chat -> {conversationId, reply}.
/// History list/load/delete have no backend endpoint, so they read the
/// `conversations` / `messages` tables directly; Row Level Security limits
/// every query to the signed-in user's rows.
class ChatService extends ChangeNotifier {
  ChatService(this._api, this._settings);
  final ApiClient _api;
  final SettingsService _settings;
  SupabaseClient get _db => Supabase.instance.client;

  final List<ChatMessage> messages = [];
  List<ConversationSummary> recent = [];
  String? conversationId;
  bool sending = false;
  String? error;

  Future<void> send(String text) async {
    final t = text.trim();
    if (t.isEmpty || sending) return;
    messages.add(ChatMessage(fromUser: true, text: t));
    sending = true;
    error = null;
    notifyListeners();
    try {
      final r = await _api.post('/api/v1/ai/chat', {
        'message': t,
        if (conversationId != null) 'conversationId': conversationId,
        ..._settings.assistantFields(),
      });
      conversationId = r['conversationId'] as String?;
      messages.add(ChatMessage(fromUser: false, text: (r['reply'] as String?) ?? ''));
      loadRecent();
    } on AppException catch (e) {
      error = e.message;
    } finally {
      sending = false;
      notifyListeners();
    }
  }

  void newConversation() {
    messages.clear();
    conversationId = null;
    error = null;
    notifyListeners();
  }

  Future<void> loadRecent() async {
    try {
      final rows = await _db.from('conversations').select('id,title').order('updated_at', ascending: false).limit(20);
      recent = [for (final r in rows) ConversationSummary(id: r['id'] as String, title: (r['title'] as String?) ?? 'Conversation')];
      notifyListeners();
    } catch (_) {
      // History is optional; chat still works.
    }
  }

  Future<void> open(String id) async {
    try {
      final rows = await _db.from('messages').select('role,content,created_at').eq('conversation_id', id).order('created_at');
      messages
        ..clear()
        ..addAll([
          for (final r in rows)
            ChatMessage(fromUser: r['role'] == 'user', text: r['content'] as String, time: DateTime.tryParse('${r['created_at']}')?.toLocal()),
        ]);
      conversationId = id;
      error = null;
    } catch (_) {
      error = 'Could not load that conversation.';
    }
    notifyListeners();
  }

  Future<void> delete(String id) async {
    try {
      await _db.from('conversations').delete().eq('id', id);
      if (conversationId == id) newConversation();
      await loadRecent();
    } catch (_) {
      error = 'Could not delete the conversation.';
      notifyListeners();
    }
  }
}
