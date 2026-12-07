import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:permission_handler/permission_handler.dart';
import '../core/errors/app_exception.dart';
import '../core/network/api_client.dart';
import 'settings_service.dart';

enum VoicePhase { idle, connecting, listening, thinking, speaking, error }

class TranscriptLine {
  TranscriptLine(this.fromUser, this.text);
  final bool fromUser;
  final String text;
}

/// Real WebRTC voice session with OpenAI Realtime:
/// 1) POST /api/v1/ai/realtime-session -> short-lived clientSecret + sdpUrl
/// 2) microphone track + "oai-events" data channel, SDP offer -> sdpUrl
/// 3) audio flows both ways; JSON events arrive on the data channel.
/// Waveform levels come from real WebRTC audio stats, not animation.
class VoiceService extends ChangeNotifier {
  VoiceService(this._api, this._settings);
  final ApiClient _api;
  final SettingsService _settings;

  RTCPeerConnection? _pc;
  MediaStream? _mic;
  RTCDataChannel? _dc;
  Timer? _statsTimer;

  VoicePhase phase = VoicePhase.idle;
  String? error;
  bool muted = false;
  bool get active => phase != VoicePhase.idle && phase != VoicePhase.error;
  final List<TranscriptLine> lines = [];
  String liveAi = '';
  double level = 0;
  final Queue<double> levels = Queue<double>();
  static const _bars = 36;

  Future<void> start() async {
    if (phase == VoicePhase.connecting || active) return;
    error = null;
    liveAi = '';
    phase = VoicePhase.connecting;
    notifyListeners();
    try {
      final perm = await Permission.microphone.request();
      if (!perm.isGranted) {
        throw AppException(perm.isPermanentlyDenied
            ? 'Microphone permission is permanently denied. Enable it in Android Settings > Apps > NOVA > Permissions.'
            : 'Microphone permission is needed to talk to the assistant.');
      }

      final s = await _api.post('/api/v1/ai/realtime-session', _settings.assistantFields(withLanguageAndVoice: true));
      final secret = s['clientSecret'] as String;
      final sdpUrl = s['sdpUrl'] as String;

      final pc = await createPeerConnection(<String, dynamic>{});
      _pc = pc;
      pc.onConnectionState = _onConnectionState;

      final mic = await navigator.mediaDevices.getUserMedia(<String, dynamic>{'audio': true, 'video': false});
      _mic = mic;
      for (final t in mic.getAudioTracks()) {
        await pc.addTrack(t, mic);
      }
      final dc = await pc.createDataChannel('oai-events', RTCDataChannelInit());
      _dc = dc;
      dc.onMessage = _onMessage;

      final offer = await pc.createOffer();
      await pc.setLocalDescription(offer);

      final answer = await Dio().post<String>(
        sdpUrl,
        data: offer.sdp,
        options: Options(
          headers: {'Authorization': 'Bearer $secret', 'Content-Type': 'application/sdp'},
          responseType: ResponseType.plain,
        ),
      );
      await pc.setRemoteDescription(RTCSessionDescription(answer.data, 'answer'));
      await Helper.setSpeakerphoneOn(true);
      _statsTimer = Timer.periodic(const Duration(milliseconds: 150), (_) => _pollLevels());
    } on AppException catch (e) {
      await _fail(e.message);
    } on DioException {
      await _fail('The voice service rejected the connection. Please try again.');
    } catch (e) {
      await _fail('Could not start voice: $e');
    }
  }

  void _onConnectionState(RTCPeerConnectionState s) {
    if (s == RTCPeerConnectionState.RTCPeerConnectionStateConnected && phase == VoicePhase.connecting) {
      phase = VoicePhase.listening;
      notifyListeners();
    } else if (s == RTCPeerConnectionState.RTCPeerConnectionStateFailed ||
        s == RTCPeerConnectionState.RTCPeerConnectionStateDisconnected) {
      if (phase != VoicePhase.idle) _fail('Voice connection lost. Tap Reconnect.');
    }
  }

  void _onMessage(RTCDataChannelMessage m) {
    if (m.isBinary) return;
    Map<String, dynamic> e;
    try {
      e = jsonDecode(m.text) as Map<String, dynamic>;
    } catch (_) {
      return;
    }
    switch (e['type']) {
      case 'input_audio_buffer.speech_started':
        // User started talking (this also interrupts the AI on the server).
        if (liveAi.isNotEmpty) {
          lines.add(TranscriptLine(false, '$liveAi …'));
          liveAi = '';
        }
        phase = VoicePhase.listening;
      case 'input_audio_buffer.speech_stopped':
        phase = VoicePhase.thinking;
      case 'response.output_audio_transcript.delta':
        phase = VoicePhase.speaking;
        liveAi += (e['delta'] as String?) ?? '';
      case 'response.output_audio_transcript.done':
        final t = (e['transcript'] as String?) ?? liveAi;
        if (t.isNotEmpty) lines.add(TranscriptLine(false, t));
        liveAi = '';
      case 'conversation.item.input_audio_transcription.completed':
        final t = (e['transcript'] as String?)?.trim() ?? '';
        if (t.isNotEmpty) lines.add(TranscriptLine(true, t));
      case 'response.done':
        if (phase != VoicePhase.error) phase = VoicePhase.listening;
      case 'error':
        error = ((e['error'] as Map?)?['message'] as String?) ?? 'Voice error';
    }
    notifyListeners();
  }

  Future<void> _pollLevels() async {
    final pc = _pc;
    if (pc == null) return;
    try {
      double mic = 0, ai = 0;
      for (final r in await pc.getStats()) {
        final raw = r.values['audioLevel'];
        final v = raw is num ? raw.toDouble() : double.tryParse('$raw');
        if (v == null) continue;
        if (r.type == 'media-source') mic = v;
        if (r.type == 'inbound-rtp') ai = v;
      }
      level = (muted ? ai : (mic > ai ? mic : ai)).clamp(0.0, 1.0);
      levels.addLast(level);
      while (levels.length > _bars) {
        levels.removeFirst();
      }
      notifyListeners();
    } catch (_) {}
  }

  void toggleMute() {
    muted = !muted;
    for (final t in _mic?.getAudioTracks() ?? const <MediaStreamTrack>[]) {
      t.enabled = !muted;
    }
    notifyListeners();
  }

  Future<void> _fail(String message) async {
    await _teardown();
    error = message;
    phase = VoicePhase.error;
    notifyListeners();
  }

  Future<void> stop() async {
    await _teardown();
    phase = VoicePhase.idle;
    error = null;
    notifyListeners();
  }

  Future<void> _teardown() async {
    _statsTimer?.cancel();
    _statsTimer = null;
    try {
      await _dc?.close();
      for (final t in _mic?.getAudioTracks() ?? const <MediaStreamTrack>[]) {
        await t.stop();
      }
      await _mic?.dispose();
      await _pc?.close();
    } catch (_) {}
    _dc = null;
    _mic = null;
    _pc = null;
    muted = false;
    level = 0;
    levels.clear();
    liveAi = '';
  }

  @override
  void dispose() {
    _teardown();
    super.dispose();
  }
}
