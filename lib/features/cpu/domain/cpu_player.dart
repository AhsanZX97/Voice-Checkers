import 'dart:math';
import 'package:voice_checkers/features/match/domain/checkers/game_state.dart';
import 'package:voice_checkers/features/match/domain/checkers/move.dart';
import 'package:voice_checkers/features/match/domain/checkers/piece.dart';
import 'package:voice_checkers/features/match/domain/checkers/position.dart';
import 'package:voice_checkers/features/match/domain/checkers/rules.dart';

/// AI difficulty level.
enum Difficulty { easy, medium, hard }

/// Synchronous CPU opponent.
///
/// For production use, call [chooseMove] inside `compute()` to avoid
/// blocking the UI thread on Hard difficulty.
class CpuPlayer {
  CpuPlayer({required this.difficulty, Random? random})
      : _random = random ?? Random();

  final Difficulty difficulty;
  final Random _random;

  int get _depth => switch (difficulty) {
        Difficulty.easy => 0,
        Difficulty.medium => 4,
        Difficulty.hard => 7,
      };

  /// Pick the best move for [state]'s current player.
  Move chooseMove(GameState state) {
    final moves = legalMoves(state);
    assert(moves.isNotEmpty, 'chooseMove called with no legal moves');

    if (difficulty == Difficulty.easy) {
      return moves[_random.nextInt(moves.length)];
    }

    final color = state.status.currentPlayer!;
    final isMaximizing = color == PieceColor.black;

    Move best = moves.first;
    var bestScore = isMaximizing ? -_inf : _inf;

    for (final move in moves) {
      final next = applyMove(state, move);
      final score = _minimax(next, _depth - 1, -_inf, _inf, !isMaximizing);
      if (isMaximizing ? score > bestScore : score < bestScore) {
        bestScore = score;
        best = move;
      }
    }
    return best;
  }

  static const double _inf = 1e9;

  double _minimax(
    GameState state,
    int depth,
    double alpha,
    double beta,
    bool maximizing,
  ) {
    final outcome = computeOutcome(state);
    if (outcome.isOver) {
      return switch (outcome) {
        GameStatus.blackWins => _inf,
        GameStatus.redWins => -_inf,
        _ => 0,
      };
    }
    if (depth == 0) return _evaluate(state);

    final moves = legalMoves(state);

    if (maximizing) {
      var value = -_inf;
      for (final move in _ordered(moves, state)) {
        final child = applyMove(state, move);
        value = max(value, _minimax(child, depth - 1, alpha, beta, false));
        alpha = max(alpha, value);
        if (beta <= alpha) break;
      }
      return value;
    } else {
      var value = _inf;
      for (final move in _ordered(moves, state)) {
        final child = applyMove(state, move);
        value = min(value, _minimax(child, depth - 1, alpha, beta, true));
        beta = min(beta, value);
        if (beta <= alpha) break;
      }
      return value;
    }
  }

  /// Move ordering: captures first (improves alpha-beta pruning).
  Iterable<Move> _ordered(List<Move> moves, GameState state) {
    if (difficulty == Difficulty.medium) return moves;
    return [...moves]..sort((a, b) => b.captured.length - a.captured.length);
  }

  /// Static evaluation: positive favors black, negative favors red.
  double _evaluate(GameState state) {
    final board = state.board;
    var score = 0.0;

    for (var r = 0; r < 8; r++) {
      for (var c = 0; c < 8; c++) {
        if ((r + c) % 2 == 0) continue;
        final pos = Position(r, c);
        final piece = board.at(pos);
        if (piece == null) continue;

        final base = piece.kind == PieceKind.king ? 3.0 : 1.0;
        // Advancement bonus for men: black goes toward row 7, red toward row 0.
        final advancement = piece.color == PieceColor.black
            ? r / 7.0
            : (7 - r) / 7.0;
        // Center control bonus.
        final centerDist = (3.5 - r).abs() + (3.5 - c).abs();
        final centerBonus = (7.0 - centerDist) / 7.0 * 0.1;

        final value = base + advancement * 0.15 + centerBonus;
        score += piece.color == PieceColor.black ? value : -value;
      }
    }
    return score;
  }
}
