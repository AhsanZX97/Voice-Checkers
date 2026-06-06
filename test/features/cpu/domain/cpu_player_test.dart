import 'package:checks/checks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voice_checkers/features/cpu/domain/cpu_player.dart';
import 'package:voice_checkers/features/match/domain/checkers/board.dart';
import 'package:voice_checkers/features/match/domain/checkers/game_state.dart';
import 'package:voice_checkers/features/match/domain/checkers/piece.dart';
import 'package:voice_checkers/features/match/domain/checkers/position.dart';
import 'package:voice_checkers/features/match/domain/checkers/rules.dart';

void main() {
  group('CpuPlayer — Easy', () {
    final cpu = CpuPlayer(difficulty: Difficulty.easy);

    test('returns a legal move from the initial position (black)', () {
      final state = GameState.initial().copyWith(status: GameStatus.blackToMove);
      final move = cpu.chooseMove(state);
      check(legalMoves(state)).contains(move);
    });

    test('still obeys forced capture', () {
      // Black man at (3,3), red man at (4,4) — black can capture.
      final board = Board.empty()
          .set(Position(3, 3), const Piece(PieceColor.black, PieceKind.man))
          .set(Position(4, 4), const Piece(PieceColor.red, PieceKind.man));
      final state = GameState(board: board, status: GameStatus.blackToMove);
      final move = cpu.chooseMove(state);
      check(move.isJump).isTrue();
    });
  });

  group('CpuPlayer — Medium', () {
    final cpu = CpuPlayer(difficulty: Difficulty.medium);

    test('returns a legal move from the initial position (black)', () {
      final state = GameState.initial().copyWith(status: GameStatus.blackToMove);
      final move = cpu.chooseMove(state);
      check(legalMoves(state)).contains(move);
    });

    test('prefers a winning capture in a trivial position', () {
      // Black king at (4,4), red man at (5,5) with landing (6,6) empty.
      // Black can capture; it should.
      final board = Board.empty()
          .set(Position(4, 4), const Piece(PieceColor.black, PieceKind.king))
          .set(Position(5, 5), const Piece(PieceColor.red, PieceKind.man));
      final state = GameState(board: board, status: GameStatus.blackToMove);
      final move = cpu.chooseMove(state);
      check(move.isJump).isTrue();
    });
  });

  group('CpuPlayer — Hard', () {
    final cpu = CpuPlayer(difficulty: Difficulty.hard);

    test('returns a legal move from the initial position (black)', () {
      final state = GameState.initial().copyWith(status: GameStatus.blackToMove);
      final move = cpu.chooseMove(state);
      check(legalMoves(state)).contains(move);
    });

    test('prefers capture over step when available', () {
      final board = Board.empty()
          .set(Position(4, 4), const Piece(PieceColor.black, PieceKind.man))
          .set(Position(5, 5), const Piece(PieceColor.red, PieceKind.man));
      final state = GameState(board: board, status: GameStatus.blackToMove);
      final move = cpu.chooseMove(state);
      check(move.isJump).isTrue();
    });
  });

  group('CpuPlayer — move is always from legalMoves', () {
    for (final diff in Difficulty.values) {
      test('${diff.name}: chosen move is always legal', () {
        final cpu = CpuPlayer(difficulty: diff);
        final state = GameState.initial().copyWith(status: GameStatus.blackToMove);
        final move = cpu.chooseMove(state);
        check(legalMoves(state)).contains(move);
      });
    }
  });
}
