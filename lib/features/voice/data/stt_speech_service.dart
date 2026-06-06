import 'dart:developer' as dev;
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:voice_checkers/features/voice/domain/speech_service.dart';

/// STT service backed by `speech_to_text`.
///
/// Android's speech recogniser reports all session errors (including
/// speech-timeout) through the global handler set in [SpeechToText.initialize],
/// not through a per-listen callback. We bridge that by storing the current
/// session's error handler in [_sessionOnError] and calling it from the global
/// handler whenever the session is active.
class SttSpeechService implements SpeechService {
  SttSpeechService() {
    _init();
  }

  final SpeechToText _stt = SpeechToText();
  bool _available = false;
  bool _listening = false;

  /// The error callback for the currently active listen session.
  void Function()? _sessionOnError;

  Future<void> _init() async {
    _available = await _stt.initialize(
      onError: _onGlobalError,
    );
  }

  void _onGlobalError(SpeechRecognitionError error) {
    dev.log(
      'STT: ${error.errorMsg} (permanent: ${error.permanent})',
      name: 'SttSpeechService',
      level: 900,
    );
    if (_listening) {
      // Reset state so startListening can re-enter.
      _listening = false;
      final cb = _sessionOnError;
      _sessionOnError = null;
      cb?.call();
    }
  }

  @override
  bool get isListening => _listening;

  @override
  Future<bool> get isAvailable async => _available;

  @override
  Future<void> startListening({
    required void Function(String text) onResult,
    required void Function() onError,
    void Function(double level)? onSoundLevel,
  }) async {
    if (!_available) {
      onError();
      return;
    }
    _listening = true;
    _sessionOnError = onError;

    await _stt.listen(
      onResult: (SpeechRecognitionResult result) {
        if (!result.finalResult) return;
        _listening = false;
        _sessionOnError = null;
        onResult(result.recognizedWords);
      },
      onSoundLevelChange: onSoundLevel == null
          ? null
          : (double db) {
              // speech_to_text reports roughly -2 dB (silence) to 10 dB (loud).
              const min = -2.0;
              const max = 10.0;
              final normalised = ((db - min) / (max - min)).clamp(0.0, 1.0);
              onSoundLevel(normalised);
            },
      listenOptions: SpeechListenOptions(
        // Keep the session alive even after brief pauses / minor errors.
        cancelOnError: false,
        // Partial results needed by some Android engines to fire a final result.
        partialResults: true,
        // Give the user a comfortable window to think before speaking.
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Future<void> stopListening() async {
    _listening = false;
    _sessionOnError = null;
    await _stt.stop();
  }

  @override
  Future<void> dispose() async {
    _listening = false;
    _sessionOnError = null;
    await _stt.stop();
  }
}
