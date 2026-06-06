import 'dart:developer' as dev;
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:voice_checkers/features/voice/domain/speech_service.dart';

/// STT service backed by `speech_to_text`.
class SttSpeechService implements SpeechService {
  SttSpeechService() {
    _init();
  }

  final SpeechToText _stt = SpeechToText();
  bool _available = false;
  bool _listening = false;

  Future<void> _init() async {
    _available = await _stt.initialize(
      onError: (e) => dev.log(
        'STT error: ${e.errorMsg}',
        name: 'SttSpeechService',
        level: 900,
      ),
    );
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
    await _stt.listen(
      onResult: (SpeechRecognitionResult result) {
        if (result.finalResult) {
          _listening = false;
          onResult(result.recognizedWords);
        }
      },
      onSoundLevelChange: onSoundLevel == null
          ? null
          : (double db) {
              // speech_to_text reports roughly -2 dB (silence) to 10 dB (loud).
              // Clamp and normalise to 0.0–1.0.
              const min = -2.0;
              const max = 10.0;
              final normalised = ((db - min) / (max - min)).clamp(0.0, 1.0);
              onSoundLevel(normalised);
            },
      listenOptions: SpeechListenOptions(
        cancelOnError: true,
        partialResults: false,
      ),
    );
  }

  @override
  Future<void> stopListening() async {
    _listening = false;
    await _stt.stop();
  }

  @override
  Future<void> dispose() async {
    await _stt.stop();
  }
}
