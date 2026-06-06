import 'package:voice_checkers/features/match/domain/checkers/position.dart';

/// A checkers move: a step (no captures) or a jump chain (1+ captures).
class Move {
  const Move({required this.from, required this.to, this.captured = const []});

  final Position from;
  final Position to;

  /// Positions of captured pieces (empty for simple steps).
  final List<Position> captured;

  bool get isJump => captured.isNotEmpty;

  @override
  bool operator ==(Object other) =>
      other is Move &&
      other.from == from &&
      other.to == to &&
      _listEquals(other.captured, captured);

  @override
  int get hashCode => Object.hash(from, to, Object.hashAll(captured));

  static bool _listEquals(List<Position> a, List<Position> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  String toString() {
    if (isJump) {
      return '${from}x$to (caps: ${captured.join(',')})';
    }
    return '$from-$to';
  }
}
