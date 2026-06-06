import 'package:voice_checkers/features/match/domain/checkers/board.dart';
import 'package:voice_checkers/features/match/domain/checkers/game_state.dart';
import 'package:voice_checkers/features/match/domain/checkers/move.dart';
import 'package:voice_checkers/features/match/domain/checkers/piece.dart';
import 'package:voice_checkers/features/match/domain/checkers/position.dart';

// ------------------------------------------------------------------ //
// Public API
// ------------------------------------------------------------------ //

/// All legal moves for the current player in [state].
///
/// Honors mandatory-capture rule: if any capture exists, only captures
/// are returned. Multi-jump chains are fully expanded.
List<Move> legalMoves(GameState state) {
  final color = state.status.currentPlayer;
  if (color == null) return [];

  final jumps = <Move>[];
  final steps = <Move>[];

  for (final pos in state.board.positionsOf(color)) {
    final piece = state.board.at(pos)!;
    final pieceJumps = _jumpChains(state.board, pos, pos, piece, []);
    if (pieceJumps.isNotEmpty) {
      jumps.addAll(pieceJumps);
    } else {
      steps.addAll(_steps(state.board, pos, piece));
    }
  }

  return jumps.isNotEmpty ? jumps : steps;
}

/// Apply [move] to [state] and return the resulting [GameState].
GameState applyMove(GameState state, Move move) {
  var board = state.board;

  for (final cap in move.captured) {
    board = board.set(cap, null);
  }

  final piece = board.at(move.from)!;
  board = board.set(move.from, null);

  final promoted = _promotionRow(piece.color) == move.to.row &&
      piece.kind == PieceKind.man;
  final movedPiece = promoted ? piece.promote() : piece;
  board = board.set(move.to, movedPiece);

  final isCapture = move.captured.isNotEmpty;
  final newClock = isCapture || promoted ? 0 : state.halfMoveClock + 1;
  final nextStatus = _nextStatus(board, state.status.currentPlayer!);

  return state.copyWith(
    board: board,
    status: nextStatus,
    halfMoveClock: newClock,
  );
}

/// Returns the current [state.status].
GameStatus outcome(GameState state) => state.status;

/// Recomputes the outcome from scratch (checks win/draw conditions).
GameStatus computeOutcome(GameState state) {
  if (state.halfMoveClock >= 80) return GameStatus.draw;
  if (state.status.isOver) return state.status;

  final color = state.status.currentPlayer!;
  final hasMove = _hasAnyMove(state.board, color);

  if (!hasMove) {
    return color == PieceColor.red ? GameStatus.blackWins : GameStatus.redWins;
  }
  return state.status;
}

// ------------------------------------------------------------------ //
// Private helpers
// ------------------------------------------------------------------ //

int _promotionRow(PieceColor color) => color == PieceColor.red ? 0 : 7;

List<int> _rowDeltas(PieceColor color, PieceKind kind) {
  if (kind == PieceKind.king) return const [-1, 1];
  return color == PieceColor.red ? const [-1] : const [1];
}

List<Move> _steps(Board board, Position pos, Piece piece) {
  final moves = <Move>[];
  for (final dr in _rowDeltas(piece.color, piece.kind)) {
    for (final dc in const [-1, 1]) {
      final dest = pos.offset(dr, dc);
      if (dest != null && board.at(dest) == null) {
        moves.add(Move(from: pos, to: dest));
      }
    }
  }
  return moves;
}

/// Recursively expands all jump chains.
///
/// [origin] is the original square (used as `from` in every resulting Move).
/// [current] is the square the piece is on right now during chain expansion.
/// [piece] is the original piece (kind before any promotion along the chain).
/// [captured] is the list of enemy squares already jumped over in this chain.
List<Move> _jumpChains(
  Board board,
  Position origin,
  Position current,
  Piece piece,
  List<Position> captured,
) {
  final available = _singleJumps(board, current, piece, captured);
  if (available.isEmpty) {
    if (captured.isEmpty) return [];
    return [Move(from: origin, to: current, captured: captured)];
  }

  final chains = <Move>[];
  for (final (enemy, landing) in available) {
    final newCaptured = [...captured, enemy];
    final promoted = piece.kind == PieceKind.man &&
        _promotionRow(piece.color) == landing.row;

    if (promoted) {
      chains.add(Move(from: origin, to: landing, captured: newCaptured));
      continue;
    }

    final nextBoard = board.set(current, null).set(enemy, null).set(landing, piece);
    final continuations =
        _jumpChains(nextBoard, origin, landing, piece, newCaptured);

    if (continuations.isNotEmpty) {
      chains.addAll(continuations);
    } else {
      chains.add(Move(from: origin, to: landing, captured: newCaptured));
    }
  }
  return chains;
}

List<(Position enemy, Position landing)> _singleJumps(
  Board board,
  Position pos,
  Piece piece,
  List<Position> alreadyCaptured,
) {
  final result = <(Position, Position)>[];
  for (final dr in _rowDeltas(piece.color, piece.kind)) {
    for (final dc in const [-1, 1]) {
      final enemy = pos.offset(dr, dc);
      if (enemy == null || alreadyCaptured.contains(enemy)) continue;
      final enemyPiece = board.at(enemy);
      if (enemyPiece == null || enemyPiece.color == piece.color) continue;
      final landing = enemy.offset(dr, dc);
      if (landing == null || board.at(landing) != null) continue;
      result.add((enemy, landing));
    }
  }
  return result;
}

bool _hasAnyMove(Board board, PieceColor color) {
  for (final pos in board.positionsOf(color)) {
    final piece = board.at(pos)!;
    if (_singleJumps(board, pos, piece, []).isNotEmpty) return true;
    if (_steps(board, pos, piece).isNotEmpty) return true;
  }
  return false;
}

GameStatus _nextStatus(Board board, PieceColor justMoved) {
  final opponent =
      justMoved == PieceColor.red ? PieceColor.black : PieceColor.red;

  if (board.countOf(opponent) == 0) {
    return justMoved == PieceColor.red
        ? GameStatus.redWins
        : GameStatus.blackWins;
  }

  if (!_hasAnyMove(board, opponent)) {
    return justMoved == PieceColor.red
        ? GameStatus.redWins
        : GameStatus.blackWins;
  }

  return opponent == PieceColor.red
      ? GameStatus.redToMove
      : GameStatus.blackToMove;
}
