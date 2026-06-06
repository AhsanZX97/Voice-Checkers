/// A position on the 8×8 board (row 0 = top, col 0 = left).
class Position {
  const Position(this.row, this.col)
      : assert(row >= 0 && row < 8),
        assert(col >= 0 && col < 8);

  final int row;
  final int col;

  bool get isValidDark => (row + col) % 2 == 1;

  Position? offset(int dr, int dc) {
    final r = row + dr;
    final c = col + dc;
    if (r < 0 || r >= 8 || c < 0 || c >= 8) return null;
    return Position(r, c);
  }

  @override
  bool operator ==(Object other) =>
      other is Position && other.row == row && other.col == col;

  @override
  int get hashCode => Object.hash(row, col);

  /// Algebraic notation: column letter (a–h) + rank number (8 at top, 1 at bottom).
  String toAlgebraic() {
    final file = String.fromCharCode('a'.codeUnitAt(0) + col);
    final rank = 8 - row;
    return '$file$rank';
  }

  @override
  String toString() => toAlgebraic();
}
