/// The color of a checkers piece.
enum PieceColor { red, black }

/// The kind of a checkers piece.
enum PieceKind { man, king }

/// An immutable checkers piece with a color and kind.
class Piece {
  const Piece(this.color, this.kind);

  final PieceColor color;
  final PieceKind kind;

  Piece promote() => Piece(color, PieceKind.king);

  @override
  bool operator ==(Object other) =>
      other is Piece && other.color == color && other.kind == kind;

  @override
  int get hashCode => Object.hash(color, kind);

  @override
  String toString() => '${color.name} ${kind.name}';
}
