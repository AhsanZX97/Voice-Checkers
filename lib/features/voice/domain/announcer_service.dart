/// Contract for the text-to-speech announcer.
abstract interface class AnnouncerService {
  /// Speaks [text], interrupting any current speech.
  Future<void> speak(String text);

  /// Stops any ongoing speech.
  Future<void> stop();

  /// Whether TTS is currently speaking.
  bool get isSpeaking;

  /// Release resources.
  Future<void> dispose();
}
