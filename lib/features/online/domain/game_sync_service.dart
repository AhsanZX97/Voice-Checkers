import 'package:voice_checkers/features/match/domain/checkers/game_state.dart';
import 'package:voice_checkers/features/match/domain/checkers/move.dart';
import 'package:voice_checkers/features/match/domain/checkers/piece.dart';

/// Synchronises a live match with Supabase Realtime.
///
/// [watchMatch] emits a pair of (state, move?) each time the opponent updates
/// the match row.  [pushMove] writes the local player's move back.
abstract interface class GameSyncService {
  /// Subscribes to changes on the given match row.
  ///
  /// Emits `(GameState, Move?)` whenever the opponent writes a new state.
  /// The [Move] is the move that produced the state; null if unavailable.
  Stream<(GameState, Move?)> watchMatch(String matchId);

  /// Writes the local player's [newState] and [lastMove] to the match row.
  Future<void> pushMove(String matchId, GameState newState, Move lastMove);

  /// Marks the match as resigned by [resigningColor].
  Future<void> resign(String matchId, PieceColor resigningColor);

  /// Cancels the Realtime subscription.
  Future<void> dispose();
}
