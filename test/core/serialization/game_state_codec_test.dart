import 'package:checks/checks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voice_checkers/core/serialization/game_state_codec.dart';
import 'package:voice_checkers/features/match/domain/checkers/board.dart';
import 'package:voice_checkers/features/match/domain/checkers/game_state.dart';
import 'package:voice_checkers/features/match/domain/checkers/move.dart';
import 'package:voice_checkers/features/match/domain/checkers/piece.dart';
import 'package:voice_checkers/features/match/domain/checkers/position.dart';

void main() {
  group('GameStateCodec — Board', () {
    test('round-trips the initial board', () {
      final board = Board.initial();
      final decoded = GameStateCodec.decodeBoard(GameStateCodec.encodeBoard(board));
      check(decoded).equals(board);
    });

    test('round-trips an empty board', () {
      final board = Board.empty();
      final decoded = GameStateCodec.decodeBoard(GameStateCodec.encodeBoard(board));
      check(decoded).equals(board);
    });

    test('round-trips a board with a king', () {
      var board = Board.empty();
      board = board.set(const Position(0, 1), const Piece(PieceColor.red, PieceKind.king));
      board = board.set(const Position(7, 6), const Piece(PieceColor.black, PieceKind.man));
      final decoded = GameStateCodec.decodeBoard(GameStateCodec.encodeBoard(board));
      check(decoded).equals(board);
    });

    test('encodes null squares correctly', () {
      final board = Board.empty();
      final json = GameStateCodec.encodeBoard(board);
      check(json).contains('null');
    });

    test('encodes all four piece types', () {
      var board = Board.empty();
      board = board.set(const Position(1, 1), const Piece(PieceColor.red, PieceKind.man));
      board = board.set(const Position(1, 3), const Piece(PieceColor.red, PieceKind.king));
      board = board.set(const Position(3, 1), const Piece(PieceColor.black, PieceKind.man));
      board = board.set(const Position(3, 3), const Piece(PieceColor.black, PieceKind.king));
      final decoded = GameStateCodec.decodeBoard(GameStateCodec.encodeBoard(board));
      check(decoded.at(const Position(1, 1))).equals(const Piece(PieceColor.red, PieceKind.man));
      check(decoded.at(const Position(1, 3))).equals(const Piece(PieceColor.red, PieceKind.king));
      check(decoded.at(const Position(3, 1))).equals(const Piece(PieceColor.black, PieceKind.man));
      check(decoded.at(const Position(3, 3))).equals(const Piece(PieceColor.black, PieceKind.king));
    });
  });

  group('GameStateCodec — Move', () {
    test('round-trips a simple step', () {
      const move = Move(from: Position(5, 2), to: Position(4, 3));
      final decoded = GameStateCodec.decodeMove(GameStateCodec.encodeMove(move));
      check(decoded).equals(move);
    });

    test('round-trips a single jump', () {
      const move = Move(
        from: Position(5, 2),
        to: Position(3, 4),
        captured: [Position(4, 3)],
      );
      final decoded = GameStateCodec.decodeMove(GameStateCodec.encodeMove(move));
      check(decoded).equals(move);
    });

    test('round-trips a multi-jump', () {
      const move = Move(
        from: Position(5, 0),
        to: Position(1, 4),
        captured: [Position(4, 1), Position(2, 3)],
      );
      final decoded = GameStateCodec.decodeMove(GameStateCodec.encodeMove(move));
      check(decoded).equals(move);
    });
  });

  group('GameStateCodec — GameState', () {
    test('round-trips initial state via encodeStateFields/decodeState', () {
      final state = GameState.initial();
      final row = <String, dynamic>{
        ...GameStateCodec.encodeStateFields(state),
        'match_status': 'active',
      };
      final decoded = GameStateCodec.decodeState(row);
      check(decoded.status).equals(GameStatus.redToMove);
      check(decoded.halfMoveClock).equals(0);
      check(decoded.board).equals(state.board);
    });

    test('encodes all GameStatus variants', () {
      for (final status in GameStatus.values) {
        final state = GameState(board: Board.empty(), status: status);
        final row = <String, dynamic>{
          ...GameStateCodec.encodeStateFields(state),
          'match_status': 'active',
        };
        final decoded = GameStateCodec.decodeState(row);
        check(decoded.status).equals(status);
      }
    });

    test('decodeState maps red_resigned to blackWins', () {
      final state = GameState.initial();
      final row = <String, dynamic>{
        ...GameStateCodec.encodeStateFields(state),
        'match_status': 'red_resigned',
      };
      final decoded = GameStateCodec.decodeState(row);
      check(decoded.status).equals(GameStatus.blackWins);
    });

    test('decodeState maps black_resigned to redWins', () {
      final state = GameState.initial();
      final row = <String, dynamic>{
        ...GameStateCodec.encodeStateFields(state),
        'match_status': 'black_resigned',
      };
      final decoded = GameStateCodec.decodeState(row);
      check(decoded.status).equals(GameStatus.redWins);
    });

    test('preserves halfMoveClock', () {
      final state = GameState(
        board: Board.initial(),
        status: GameStatus.blackToMove,
        halfMoveClock: 17,
      );
      final row = <String, dynamic>{
        ...GameStateCodec.encodeStateFields(state),
        'match_status': 'active',
      };
      check(GameStateCodec.decodeState(row).halfMoveClock).equals(17);
    });
  });
}
