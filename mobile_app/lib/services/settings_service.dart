import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/config/app_config.dart';

/// Local, non-secret preferences. The backend receives name/personality/
/// language/voice with each chat and voice request.
class SettingsService extends ChangeNotifier {
  SettingsService._(this._p);
  final SharedPreferences _p;
  static Future<SettingsService> load() async => SettingsService._(await SharedPreferences.getInstance());

  String get baseUrl => _p.getString('baseUrl') ?? AppConfig.defaultBaseUrl;
  String get assistantName => _p.getString('assistantName') ?? 'NOVA';
  String get personality => _p.getString('personality') ?? '';
  String get voice => _p.getString('voice') ?? 'marin';
  String get language => _p.getString('language') ?? 'en';
  ThemeMode get themeMode => (_p.getBool('dark') ?? true) ? ThemeMode.dark : ThemeMode.light;

  Future<void> _set(String k, String v) async {
    await _p.setString(k, v);
    notifyListeners();
  }

  Future<void> setBaseUrl(String v) => _set('baseUrl', v.trim().replaceAll(RegExp(r'/+$'), ''));
  Future<void> setAssistantName(String v) => _set('assistantName', v.trim().isEmpty ? 'NOVA' : v.trim());
  Future<void> setPersonality(String v) => _set('personality', v.trim());
  Future<void> setVoice(String v) => _set('voice', v);
  Future<void> setLanguage(String v) => _set('language', v);
  Future<void> setDark(bool v) async {
    await _p.setBool('dark', v);
    notifyListeners();
  }

  /// Fields the backend accepts on /ai/chat and /ai/realtime-session.
  Map<String, dynamic> assistantFields({bool withLanguageAndVoice = false}) => {
        'assistantName': assistantName,
        if (personality.isNotEmpty) 'personality': personality,
        if (withLanguageAndVoice) 'language': language,
        if (withLanguageAndVoice) 'voice': voice,
      };
}
