import 'dart:convert';

import 'package:voice_checkers/features/match/domain/checkers/board.dart';
import 'package:voice_checkers/features/match/domain/checkers/game_state.dart';
import 'package:voice_checkers/features/match/domain/checkers/move.dart';
import 'package:voice_checkers/features/match/domain/checkers/piece.dart';
import 'package:voice_checkers/features/match/domain/checkers/position.dart';

/// Converts [GameState] and related types to/from JSON for Supabase storage.
///
/// Board is encoded as a 64-element JSON array where null = empty square and
/// a string like "red_man" or "black_king" = a piece.
class GameStateCodec {
  const GameStateCodec._();

  // ------------------------------------------------------------------ //
  // Board
  // ------------------------------------------------------------------ //

  /// Encodes the board as a JSON string (64-element array).
  static String encodeBoard(Board board) {
    final list = List<String?>.generate(64, (i) {
      final piece = board.at(Position(i ~/ 8, i % 8));
      return piece == null ? null : '${piece.color.name}_${piece.kind.name}';
    });
    return jsonEncode(list);
  }

  /// Decodes a board from a JSON string produced by [encodeBoard].
  static Board decodeBoard(String json) {
    final list = jsonDecode(json) as List<dynamic>;
    final squares = list.map<Piece?>((e) {
      if (e == null) return null;
      final parts = (e as String).split('_');
      final color =
          PieceColor.values.firstWhere((c) => c.name == parts[0]);
      final kind =
          PieceKind.values.firstWhere((k) => k.name == parts[1]);
      return Piece(color, kind);
    }).toList();
    return Board.fromSquares(squares);
  }

  // ------------------------------------------------------------------ //
  // Move
  // ------------------------------------------------------------------ //

  /// Encodes a move to a compact JSON string.
  static String encodeMove(Move move) => jsonEncode({
        'from': [move.from.row, move.from.col],
        'to': [move.to.row, move.to.col],
        'captured': move.captured
            .map((p) => [p.row, p.col])
            .toList(),
      });

  /// Decodes a move from a JSON string produced by [encodeMove].
  static Move decodeMove(String json) {
    final map = jsonDecode(json) as Map<String, dynamic>;
    return Move(
      from: _decodePosition(map['from'] as List<dynamic>),
      to: _decodePosition(map['to'] as List<dynamic>),
      captured: (map['captured'] as List<dynamic>)
          .map((p) => _decodePosition(p as List<dynamic>))
          .toList(),
    );
  }

  // ------------------------------------------------------------------ //
  // GameState ↔ Supabase row fields
  // ------------------------------------------------------------------ //

  /// Returns the Supabase column values representing [state].
  ///
  /// Pair with [decodeState] when reading rows back.
  static Map<String, Object?> encodeStateFields(GameState state) => {
        'board_json': encodeBoard(state.board),
        'game_status': _encodeGameStatus(state.status),
        'half_move_clock': state.halfMoveClock,
      };

  /// Rebuilds a [GameState] from a Supabase match row.
  ///
  /// Checks [match_status] first so resign events are handled correctly.
  static GameState decodeState(Map<String, dynamic> row) {
    final matchStatus = row['match_status'] as String? ?? 'active';
    final GameStatus status;

    switch (matchStatus) {
      case 'red_resigned':
        status = GameStatus.blackWins;
      case 'black_resigned':
        status = GameStatus.redWins;
      default:
        status = _decodeGameStatus(row['game_status'] as String);
    }

    return GameState(
      board: decodeBoard(row['board_json'] as String),
      status: status,
      halfMoveClock: row['half_move_clock'] as int? ?? 0,
    );
  }

  // ------------------------------------------------------------------ //
  // Helpers
  // ------------------------------------------------------------------ //

  static Position _decodePosition(List<dynamic> list) =>
      Position(list[0] as int, list[1] as int);

  static String _encodeGameStatus(GameStatus s) => s.name;

  static GameStatus _decodeGameStatus(String s) =>
      GameStatus.values.firstWhere(
        (v) => v.name == s,
        orElse: () => GameStatus.redToMove,
      );
}
