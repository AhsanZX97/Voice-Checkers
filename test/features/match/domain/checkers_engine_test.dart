import 'package:checks/checks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voice_checkers/features/match/domain/checkers/board.dart';
import 'package:voice_checkers/features/match/domain/checkers/game_state.dart';
import 'package:voice_checkers/features/match/domain/checkers/move.dart';
import 'package:voice_checkers/features/match/domain/checkers/piece.dart';
import 'package:voice_checkers/features/match/domain/checkers/position.dart';
import 'package:voice_checkers/features/match/domain/checkers/rules.dart';

void main() {
  // --- Helpers ---

  /// Board with a single piece at [pos].
  Board singlePiece(Position pos, PieceColor color, PieceKind kind) =>
      Board.empty().set(pos, Piece(color, kind));

  GameState stateWith({
    required Board board,
    GameStatus status = GameStatus.redToMove,
  }) =>
      GameState(board: board, status: status);

  // ------------------------------------------------------------------ //
  group('Position', () {
    test('algebraic round-trips for a1 (bottom-left from red view)', () {
      final p = Position(7, 0);
      check(p.toAlgebraic()).equals('a1');
    });

    test('h8 is top-right', () {
      final p = Position(0, 7);
      check(p.toAlgebraic()).equals('h8');
    });

    test('offset returns null when out of bounds', () {
      check(const Position(0, 0).offset(-1, 0)).isNull();
      check(const Position(7, 7).offset(0, 1)).isNull();
    });
  });

  // ------------------------------------------------------------------ //
  group('Board', () {
    test('initial board has 12 red and 12 black pieces', () {
      final b = Board.initial();
      check(b.countOf(PieceColor.red)).equals(12);
      check(b.countOf(PieceColor.black)).equals(12);
    });

    test('red starts in rows 5–7', () {
      final b = Board.initial();
      for (var r = 5; r <= 7; r++) {
        for (var c = 0; c < 8; c++) {
          if ((r + c) % 2 == 1) {
            check(b.at(Position(r, c))?.color).equals(PieceColor.red);
          }
        }
      }
    });

    test('dark squares in rows 0–2 are black pieces', () {
      final b = Board.initial();
      for (var r = 0; r <= 2; r++) {
        for (var c = 0; c < 8; c++) {
          if ((r + c) % 2 == 1) {
            check(b.at(Position(r, c))?.color).equals(PieceColor.black);
          }
        }
      }
    });

    test('rows 3–4 are empty', () {
      final b = Board.initial();
      for (var r = 3; r <= 4; r++) {
        for (var c = 0; c < 8; c++) {
          check(b.at(Position(r, c))).isNull();
        }
      }
    });
  });

  // ------------------------------------------------------------------ //
  group('legalMoves — simple step (red man)', () {
    test('red man at center moves diagonally forward (up = decreasing row)', () {
      final board = singlePiece(Position(4, 3), PieceColor.red, PieceKind.man);
      final state = stateWith(board: board);
      final moves = legalMoves(state);
      final tos = moves.map((m) => m.to).toSet();
      check(tos).contains(Position(3, 2));
      check(tos).contains(Position(3, 4));
    });

    test('red man on the left edge can only move right-forward', () {
      final board = singlePiece(Position(4, 0), PieceColor.red, PieceKind.man);
      final state = stateWith(board: board);
      final moves = legalMoves(state);
      check(moves).has((l) => l.length, 'length').equals(1);
      check(moves.first.to).equals(Position(3, 1));
    });

    test('black man moves diagonally forward (down = increasing row)', () {
      final board =
          singlePiece(Position(3, 3), PieceColor.black, PieceKind.man);
      final state = stateWith(board: board, status: GameStatus.blackToMove);
      final moves = legalMoves(state);
      final tos = moves.map((m) => m.to).toSet();
      check(tos).contains(Position(4, 2));
      check(tos).contains(Position(4, 4));
    });
  });

  // ------------------------------------------------------------------ //
  group('legalMoves — king', () {
    test('king can move in all 4 diagonal directions', () {
      final board = singlePiece(Position(4, 4), PieceColor.red, PieceKind.king);
      final state = stateWith(board: board);
      final moves = legalMoves(state);
      final tos = moves.map((m) => m.to).toSet();
      check(tos).contains(Position(3, 3));
      check(tos).contains(Position(3, 5));
      check(tos).contains(Position(5, 3));
      check(tos).contains(Position(5, 5));
    });
  });

  // ------------------------------------------------------------------ //
  group('legalMoves — mandatory capture', () {
    test('single capture available: only capture is legal', () {
      var board = Board.empty()
          .set(Position(4, 4), const Piece(PieceColor.red, PieceKind.man))
          .set(Position(3, 5), const Piece(PieceColor.black, PieceKind.man));
      final state = stateWith(board: board);
      final moves = legalMoves(state);
      check(moves).has((l) => l.length, 'length').equals(1);
      check(moves.first.isJump).isTrue();
      check(moves.first.to).equals(Position(2, 6));
    });

    test('when capture exists, non-capture steps are excluded', () {
      var board = Board.empty()
          .set(Position(5, 3), const Piece(PieceColor.red, PieceKind.man))
          .set(Position(4, 4), const Piece(PieceColor.black, PieceKind.man));
      final state = stateWith(board: board);
      final moves = legalMoves(state);
      check(moves.every((m) => m.isJump)).isTrue();
    });

    test('multi-jump: chain continues while further jumps are available', () {
      // Red man at (5,0) can jump black at (4,1) to (3,2),
      // then again over black at (2,3) to (1,4).
      var board = Board.empty()
          .set(Position(5, 0), const Piece(PieceColor.red, PieceKind.man))
          .set(Position(4, 1), const Piece(PieceColor.black, PieceKind.man))
          .set(Position(2, 3), const Piece(PieceColor.black, PieceKind.man));
      final state = stateWith(board: board);
      final moves = legalMoves(state);
      // Should contain the double jump
      final doubleJump = moves.where(
        (m) => m.to == Position(1, 4) && m.captured.length == 2,
      );
      check(doubleJump).has((l) => l.length, 'length').isGreaterOrEqual(1);
    });
  });

  // ------------------------------------------------------------------ //
  group('applyMove', () {
    test('simple step moves piece and switches turn', () {
      final board = Board.empty()
          .set(Position(4, 3), const Piece(PieceColor.red, PieceKind.man))
          .set(Position(0, 1), const Piece(PieceColor.black, PieceKind.man));
      final s0 = stateWith(board: board);
      final m = Move(from: Position(4, 3), to: Position(3, 4));
      final s1 = applyMove(s0, m);
      check(s1.board.at(Position(4, 3))).isNull();
      check(s1.board.at(Position(3, 4))?.color).equals(PieceColor.red);
      check(s1.status).equals(GameStatus.blackToMove);
    });

    test('capture removes the jumped piece', () {
      var board = Board.empty()
          .set(Position(4, 4), const Piece(PieceColor.red, PieceKind.man))
          .set(Position(3, 5), const Piece(PieceColor.black, PieceKind.man));
      final s0 = stateWith(board: board);
      final m = Move(
        from: Position(4, 4),
        to: Position(2, 6),
        captured: [Position(3, 5)],
      );
      final s1 = applyMove(s0, m);
      check(s1.board.at(Position(3, 5))).isNull();
      check(s1.board.at(Position(4, 4))).isNull();
      check(s1.board.at(Position(2, 6))?.color).equals(PieceColor.red);
    });

    test('promotion: red man reaching row 0 becomes a king', () {
      final board = singlePiece(Position(1, 2), PieceColor.red, PieceKind.man);
      final s0 = stateWith(board: board);
      final m = Move(from: Position(1, 2), to: Position(0, 3));
      final s1 = applyMove(s0, m);
      check(s1.board.at(Position(0, 3))?.kind).equals(PieceKind.king);
    });

    test('promotion: black man reaching row 7 becomes a king', () {
      final board =
          singlePiece(Position(6, 3), PieceColor.black, PieceKind.man);
      final s0 = stateWith(board: board, status: GameStatus.blackToMove);
      final m = Move(from: Position(6, 3), to: Position(7, 4));
      final s1 = applyMove(s0, m);
      check(s1.board.at(Position(7, 4))?.kind).equals(PieceKind.king);
    });

    test('half-move clock resets on capture', () {
      var board = Board.empty()
          .set(Position(4, 4), const Piece(PieceColor.red, PieceKind.man))
          .set(Position(3, 5), const Piece(PieceColor.black, PieceKind.man));
      final s0 = GameState(board: board, status: GameStatus.redToMove, halfMoveClock: 10);
      final m = Move(
        from: Position(4, 4),
        to: Position(2, 6),
        captured: [Position(3, 5)],
      );
      final s1 = applyMove(s0, m);
      check(s1.halfMoveClock).equals(0);
    });

    test('half-move clock increments on step', () {
      final board = singlePiece(Position(4, 3), PieceColor.red, PieceKind.man);
      final s0 = GameState(board: board, status: GameStatus.redToMove, halfMoveClock: 5);
      final m = Move(from: Position(4, 3), to: Position(3, 4));
      final s1 = applyMove(s0, m);
      check(s1.halfMoveClock).equals(6);
    });
  });

  // ------------------------------------------------------------------ //
  group('outcome / win conditions', () {
    test('red wins when black has no pieces', () {
      final board = singlePiece(Position(4, 3), PieceColor.red, PieceKind.man);
      final state = GameState(board: board, status: GameStatus.blackToMove);
      check(outcome(state)).equals(GameStatus.blackToMove);
      // After computing no legal moves for black it should be redWins
      // (outcome checks this internally).
      check(computeOutcome(state)).equals(GameStatus.redWins);
    });

    test('black wins when red has no pieces', () {
      final board =
          singlePiece(Position(3, 3), PieceColor.black, PieceKind.man);
      final state = GameState(board: board, status: GameStatus.redToMove);
      check(computeOutcome(state)).equals(GameStatus.blackWins);
    });

    test('draw by 40-move rule (halfMoveClock >= 80)', () {
      final board = Board.initial();
      final state = GameState(
        board: board,
        status: GameStatus.redToMove,
        halfMoveClock: 80,
      );
      check(computeOutcome(state)).equals(GameStatus.draw);
    });

    test('game continues while both sides have pieces and moves', () {
      final state = GameState.initial();
      check(computeOutcome(state)).equals(GameStatus.redToMove);
    });
  });
}
