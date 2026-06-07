import 'package:voice_checkers/features/match/domain/checkers/piece.dart';
import 'package:voice_checkers/features/match/domain/checkers/position.dart';

/// Immutable 8×8 board backed by a 64-slot list.
class Board {
  Board._(List<Piece?> squares) : _squares = List.unmodifiable(squares);

  final List<Piece?> _squares;

  static int _index(Position p) => p.row * 8 + p.col;

  Piece? at(Position p) => _squares[_index(p)];

  Board set(Position p, Piece? piece) {
    final copy = List<Piece?>.from(_squares);
    copy[_index(p)] = piece;
    return Board._(copy);
  }

  Board move(Position from, Position to) =>
      set(from, null).set(to, at(from));

  /// All positions with a piece of the given color.
  Iterable<Position> positionsOf(PieceColor color) sync* {
    for (var r = 0; r < 8; r++) {
      for (var c = 0; c < 8; c++) {
        final p = Position(r, c);
        if (at(p)?.color == color) yield p;
      }
    }
  }

  int countOf(PieceColor color) =>
      _squares.where((p) => p?.color == color).length;

  /// Standard starting position: red at rows 5–7, black at rows 0–2.
  factory Board.initial() {
    final squares = List<Piece?>.filled(64, null);
    for (var r = 0; r < 8; r++) {
      for (var c = 0; c < 8; c++) {
        if ((r + c) % 2 == 0) continue;
        if (r < 3) {
          squares[r * 8 + c] = const Piece(PieceColor.black, PieceKind.man);
        } else if (r > 4) {
          squares[r * 8 + c] = const Piece(PieceColor.red, PieceKind.man);
        }
      }
    }
    return Board._(squares);
  }

  factory Board.empty() => Board._(List.filled(64, null));

  /// Creates a board from a 64-slot list (index 0 = row 0, col 0).
  factory Board.fromSquares(List<Piece?> squares) {
    assert(squares.length == 64);
    return Board._(squares);
  }

  @override
  bool operator ==(Object other) =>
      other is Board &&
      _squares.length == other._squares.length &&
      List.generate(_squares.length, (i) => _squares[i] == other._squares[i])
          .every((e) => e);

  @override
  int get hashCode => Object.hashAll(_squares);
}
