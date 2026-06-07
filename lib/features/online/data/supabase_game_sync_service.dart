import 'dart:async';
import 'dart:developer' as developer;

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voice_checkers/core/serialization/game_state_codec.dart';
import 'package:voice_checkers/features/match/domain/checkers/game_state.dart';
import 'package:voice_checkers/features/match/domain/checkers/move.dart';
import 'package:voice_checkers/features/match/domain/checkers/piece.dart';
import 'package:voice_checkers/features/online/domain/game_sync_service.dart';

/// Supabase Realtime game synchronisation.
///
/// Subscribes to UPDATE events on the `matches` row and exposes them as a
/// `(GameState, Move?)` stream.  [pushMove] writes the local player's
/// move back; [resign] sets the appropriate terminal match_status.
class SupabaseGameSyncService implements GameSyncService {
  SupabaseGameSyncService({required SupabaseClient client})
      : _client = client;

  final SupabaseClient _client;
  RealtimeChannel? _channel;

  @override
  Stream<(GameState, Move?)> watchMatch(String matchId) {
    final controller = StreamController<(GameState, Move?)>.broadcast();

    _channel = _client
        .channel('match_$matchId')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'matches',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id',
            value: matchId,
          ),
          callback: (payload) {
            try {
              final row = payload.newRecord;
              if (row.isEmpty) return;

              final state = GameStateCodec.decodeState(row);
              final moveJson = row['last_move_json'] as String?;
              final move =
                  moveJson != null ? GameStateCodec.decodeMove(moveJson) : null;

              controller.add((state, move));
            } catch (e, st) {
              developer.log('watchMatch decode error: $e',
                  name: 'game_sync', error: e, stackTrace: st);
            }
          },
        )
        .subscribe();

    return controller.stream;
  }

  @override
  Future<void> pushMove(
      String matchId, GameState newState, Move lastMove) async {
    try {
      await _client.from('matches').update({
        ...GameStateCodec.encodeStateFields(newState),
        'last_move_json': GameStateCodec.encodeMove(lastMove),
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', matchId);
    } catch (e, st) {
      developer.log('pushMove error: $e',
          name: 'game_sync', error: e, stackTrace: st);
    }
  }

  @override
  Future<void> resign(String matchId, PieceColor resigningColor) async {
    final status = resigningColor == PieceColor.red
        ? 'red_resigned'
        : 'black_resigned';
    try {
      await _client.from('matches').update({
        'match_status': status,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', matchId);
    } catch (e, st) {
      developer.log('resign error: $e',
          name: 'game_sync', error: e, stackTrace: st);
    }
  }

  @override
  Future<void> dispose() async {
    await _channel?.unsubscribe();
    _channel = null;
  }
}
