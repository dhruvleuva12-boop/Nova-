import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Authentication goes straight to Supabase Auth (the backend has no auth
/// endpoints; it only verifies the Supabase access token).
class AuthService extends ChangeNotifier {
  AuthService() {
    _sub = _client.auth.onAuthStateChange.listen((_) => notifyListeners());
  }
  final SupabaseClient _client = Supabase.instance.client;
  late final StreamSubscription<AuthState> _sub;

  bool busy = false;
  String? error;
  User? get user => _client.auth.currentUser;
  bool get signedIn => _client.auth.currentSession != null;
  String? get accessToken => _client.auth.currentSession?.accessToken;

  Future<bool> signIn(String email, String password) => _run(() => _client.auth.signInWithPassword(email: email.trim(), password: password));

  /// Returns true when a session exists afterwards. If email confirmation is
  /// enabled in Supabase, the user must confirm first and this returns false.
  Future<bool> signUp(String email, String password) async {
    final ok = await _run(() => _client.auth.signUp(email: email.trim(), password: password));
    if (ok && !signedIn) error = 'Account created. Confirm your email, then sign in.';
    return ok && signedIn;
  }

  Future<void> signOut() => _client.auth.signOut();

  Future<bool> _run(Future<void> Function() action) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on AuthException catch (e) {
      error = e.message;
      return false;
    } catch (_) {
      error = 'Could not reach Supabase. Check your internet connection.';
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
