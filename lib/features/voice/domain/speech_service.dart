/// Contract for the speech-to-text service.
abstract interface class SpeechService {
  /// Start listening. Calls [onResult] when a phrase is recognized.
  ///
  /// [onSoundLevel] fires continuously with a normalised level 0.0–1.0
  /// while the mic is open. Use it to drive a volume visualiser.
  Future<void> startListening({
    required void Function(String text) onResult,
    required void Function() onError,
    void Function(double level)? onSoundLevel,
  });

  /// Stop listening.
  Future<void> stopListening();

  /// Whether the service is currently listening.
  bool get isListening;

  /// Whether speech recognition is available on this device.
  Future<bool> get isAvailable;

  /// Release resources.
  Future<void> dispose();
}
