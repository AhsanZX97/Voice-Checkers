import 'package:voice_checkers/features/match/domain/checkers/board.dart';
import 'package:voice_checkers/features/match/domain/checkers/piece.dart';

/// The overall status of the game.
enum GameStatus {
  redToMove,
  blackToMove,
  redWins,
  blackWins,
  draw;

  bool get isOver =>
      this == GameStatus.redWins ||
      this == GameStatus.blackWins ||
      this == GameStatus.draw;

  PieceColor? get currentPlayer => switch (this) {
        GameStatus.redToMove => PieceColor.red,
        GameStatus.blackToMove => PieceColor.black,
        _ => null,
      };
}

/// Immutable game state: board + status + half-move clock (for draw rule).
class GameState {
  const GameState({
    required this.board,
    required this.status,
    this.halfMoveClock = 0,
  });

  final Board board;
  final GameStatus status;

  /// Moves since last capture or promotion (for 40-move draw rule).
  final int halfMoveClock;

  GameState copyWith({
    Board? board,
    GameStatus? status,
    int? halfMoveClock,
  }) =>
      GameState(
        board: board ?? this.board,
        status: status ?? this.status,
        halfMoveClock: halfMoveClock ?? this.halfMoveClock,
      );

  factory GameState.initial() => GameState(
        board: Board.initial(),
        status: GameStatus.redToMove,
      );
}
