import 'dart:developer' as dev;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:voice_checkers/features/voice/domain/announcer_service.dart';

/// TTS announcer backed by `flutter_tts`.
class FlutterTtsAnnouncer implements AnnouncerService {
  FlutterTtsAnnouncer() {
    _init();
  }

  final FlutterTts _tts = FlutterTts();
  bool _speaking = false;

  Future<void> _init() async {
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(0.5);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
    _tts.setStartHandler(() => _speaking = true);
    _tts.setCompletionHandler(() => _speaking = false);
    _tts.setErrorHandler((msg) {
      dev.log('TTS error: $msg', name: 'FlutterTtsAnnouncer', level: 900);
      _speaking = false;
    });
  }

  @override
  bool get isSpeaking => _speaking;

  @override
  Future<void> speak(String text) async {
    await _tts.stop();
    await _tts.speak(text);
  }

  @override
  Future<void> stop() => _tts.stop();

  @override
  Future<void> dispose() => _tts.stop();
}
