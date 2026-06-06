import 'package:flutter/foundation.dart';
import 'package:voice_checkers/features/match/domain/checkers/game_state.dart';
import 'package:voice_checkers/features/match/domain/checkers/move.dart';
import 'package:voice_checkers/features/match/domain/checkers/piece.dart';
import 'package:voice_checkers/features/match/domain/checkers/position.dart';
import 'package:voice_checkers/features/match/domain/checkers/rules.dart';
import 'package:voice_checkers/features/voice/domain/announcer_service.dart';
import 'package:voice_checkers/features/voice/domain/move_speech_parser.dart';
import 'package:voice_checkers/features/voice/domain/speech_service.dart';
import 'package:voice_checkers/features/voice/presentation/audio_icon.dart';

/// Game mode for this match.
enum GameMode { hotseat, cpu }

/// ViewModel for a single match.
///
/// Owns [GameState] and wires together tapping, voice, and AI turns.
class GameController extends ChangeNotifier {
  GameController({
    required this.redName,
    required this.blackName,
    required this.mode,
    AnnouncerService? announcer,
    SpeechService? speech,
  })  : _announcer = announcer,
        _speech = speech,
        _state = GameState.initial() {
    _announce('$redName vs $blackName. Red moves first.');
  }

  final String redName;
  final String blackName;
  final GameMode mode;

  final AnnouncerService? _announcer;
  final SpeechService? _speech;
  final MoveSpeechParser _parser = const MoveSpeechParser();

  GameState _state;
  Position? _selected;
  AudioState _bottomAudio = AudioState.idle;
  AudioState _topAudio = AudioState.idle;
  double _soundLevel = 0.0;

  GameState get state => _state;
  Position? get selected => _selected;
  AudioState get bottomAudio => _bottomAudio;
  AudioState get topAudio => _topAudio;

  /// Normalised mic input level 0.0–1.0 while listening; 0.0 otherwise.
  double get soundLevel => _soundLevel;

  List<Move> get highlightedMoves => _selected == null
      ? []
      : legalMoves(_state)
          .where((m) => m.from == _selected)
          .toList(growable: false);

  List<Move> get allLegalMoves => legalMoves(_state);
  bool get isOver => _state.status.isOver;

  PieceColor? get winner => switch (_state.status) {
        GameStatus.redWins => PieceColor.red,
        GameStatus.blackWins => PieceColor.black,
        _ => null,
      };

  // ------------------------------------------------------------------ //
  // Tap input
  // ------------------------------------------------------------------ //

  void selectSquare(Position pos) {
    if (isOver) return;
    final currentColor = _state.status.currentPlayer;
    if (currentColor == null) return;

    if (_selected == null) {
      final piece = _state.board.at(pos);
      if (piece?.color == currentColor) {
        _selected = pos;
        notifyListeners();
      }
      return;
    }

    final legal = legalMoves(_state);
    final matchingMove =
        legal.where((m) => m.from == _selected && m.to == pos);

    if (matchingMove.isNotEmpty) {
      _applyMove(matchingMove.first);
      return;
    }

    final piece = _state.board.at(pos);
    if (piece?.color == currentColor) {
      _selected = pos;
    } else {
      _selected = null;
    }
    notifyListeners();
  }

  // ------------------------------------------------------------------ //
  // Voice input
  // ------------------------------------------------------------------ //

  Future<void> startListening() async {
    if (isOver) return;
    final speech = _speech;
    if (speech == null) return;
    if (_announcer?.isSpeaking == true) return;

    _setAudioState(AudioState.listening);
    await speech.startListening(
      onResult: onSpeechResult,
      onError: _onSpeechError,
      onSoundLevel: (level) {
        _soundLevel = level;
        notifyListeners();
      },
    );
  }

  Future<void> stopListening() async {
    await _speech?.stopListening();
    _soundLevel = 0.0;
    _setAudioState(AudioState.idle);
  }

  void onSpeechResult(String text) {
    _soundLevel = 0.0;
    _setAudioState(AudioState.idle);
    final parsed = _parser.parse(text);
    if (parsed == null) {
      _announce("Sorry, I didn't catch that. Try again.");
      return;
    }

    final (from, to) = parsed;
    final legal = legalMoves(_state);
    final match = legal.where((m) => m.from == from && m.to == to);

    if (match.isEmpty) {
      _announce("That move isn't legal. Try a different square.");
      return;
    }
    _applyMove(match.first);
  }

  void _onSpeechError() {
    _setAudioState(AudioState.error);
    Future.delayed(const Duration(seconds: 2), () {
      _setAudioState(AudioState.idle);
    });
  }

  // ------------------------------------------------------------------ //
  // Direct move submission (CPU)
  // ------------------------------------------------------------------ //

  bool submitMove(Move move) {
    if (isOver) return false;
    final legal = legalMoves(_state);
    final match = legal.where((m) => m.from == move.from && m.to == move.to);
    if (match.isEmpty) return false;
    _applyMove(match.first);
    return true;
  }

  // ------------------------------------------------------------------ //
  // Internal
  // ------------------------------------------------------------------ //

  void _applyMove(Move move) {
    final movingPiece = _state.board.at(move.from);
    _state = applyMove(_state, move);
    _selected = null;

    final movedPiece = _state.board.at(move.to);
    final wasPromoted =
        movingPiece?.kind == PieceKind.man &&
        movedPiece?.kind == PieceKind.king;

    final fromStr = move.from.toAlgebraic().toUpperCase();
    final toStr = move.to.toAlgebraic().toUpperCase();
    var announcement = '$fromStr to $toStr';
    if (move.isJump) announcement += ', captures ${move.captured.length}';
    if (wasPromoted) announcement += '. King me!';

    _announce(announcement);
    notifyListeners();
  }

  void _setAudioState(AudioState s) {
    final isRed = _state.status.currentPlayer == PieceColor.red;
    if (isRed) {
      _bottomAudio = s;
    } else {
      _topAudio = s;
    }
    notifyListeners();
  }

  void _announce(String text) {
    _setAudioState(AudioState.speaking);
    _announcer?.speak(text).then((_) => _setAudioState(AudioState.idle));
  }

  void restart() {
    _state = GameState.initial();
    _selected = null;
    _bottomAudio = AudioState.idle;
    _topAudio = AudioState.idle;
    notifyListeners();
    _announce('$redName vs $blackName. Red moves first.');
  }
}
