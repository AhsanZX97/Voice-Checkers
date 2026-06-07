import 'dart:async';
import 'dart:developer' as developer;

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voice_checkers/core/serialization/game_state_codec.dart';
import 'package:voice_checkers/features/match/domain/checkers/game_state.dart';
import 'package:voice_checkers/features/match/domain/checkers/piece.dart';
import 'package:voice_checkers/features/online/domain/auth_service.dart';
import 'package:voice_checkers/features/online/domain/matchmaking_service.dart';
import 'package:voice_checkers/features/online/domain/online_match.dart';

/// Supabase-backed matchmaking.
///
/// Flow:
///   1. Scans `matchmaking_queue` for an unmatched opponent.
///   2a. Found → atomically claim it, create the `matches` row, yield black.
///   2b. Not found → insert ourselves, subscribe to `matches` via Realtime,
///       yield red once the opponent creates the row.
class SupabaseMatchmakingService implements MatchmakingService {
  SupabaseMatchmakingService({
    required SupabaseClient client,
    required AuthService auth,
  })  : _client = client,
        _auth = auth;

  final SupabaseClient _client;
  final AuthService _auth;

  String? _queueEntryId;
  RealtimeChannel? _channel;

  @override
  Stream<OnlineMatch> findOrCreateMatch(String playerName) async* {
    final userId = _auth.currentUserId;
    if (userId == null) {
      developer.log('findOrCreateMatch: no authenticated user',
          name: 'matchmaking');
      return;
    }

    // Attempt to claim an existing waiting entry.
    final match = await _tryClaimEntry(userId, playerName);
    if (match != null) {
      yield match;
      return;
    }

    // No entry to claim — insert ourselves and wait.
    _queueEntryId = await _insertQueueEntry(userId, playerName);
    yield* _waitForMatch(userId, playerName);
  }

  /// Scans the queue and atomically claims the first available entry.
  Future<OnlineMatch?> _tryClaimEntry(
      String userId, String playerName) async {
    final rows = await _client
        .from('matchmaking_queue')
        .select()
        .eq('status', 'waiting')
        .neq('player_id', userId)
        .order('created_at')
        .limit(5);

    for (final entry in rows as List<dynamic>) {
      final row = entry as Map<String, dynamic>;
      // Conditional update: only succeeds if status is still 'waiting'.
      final updated = await _client
          .from('matchmaking_queue')
          .update({'status': 'matched'})
          .eq('id', row['id'] as String)
          .eq('status', 'waiting')
          .select()
          .maybeSingle();

      if (updated == null) continue; // Someone else claimed it first.

      // Create the match row (we are black, the waiter is red).
      final initial = GameState.initial();
      final matchData = await _client.from('matches').insert({
        'red_player_id': row['player_id'],
        'black_player_id': userId,
        'red_player_name': row['player_name'],
        'black_player_name': playerName,
        ...GameStateCodec.encodeStateFields(initial),
        'match_status': 'active',
      }).select().single();

      return OnlineMatch(
        id: matchData['id'] as String,
        redPlayerId: row['player_id'] as String,
        blackPlayerId: userId,
        redPlayerName: row['player_name'] as String,
        blackPlayerName: playerName,
        localColor: PieceColor.black,
      );
    }
    return null;
  }

  Future<String> _insertQueueEntry(
      String userId, String playerName) async {
    final data = await _client.from('matchmaking_queue').insert({
      'player_id': userId,
      'player_name': playerName,
      'status': 'waiting',
    }).select().single();
    return data['id'] as String;
  }

  /// Returns a stream that emits once when the opponent creates the match row.
  Stream<OnlineMatch> _waitForMatch(String userId, String playerName) {
    final controller = StreamController<OnlineMatch>.broadcast();

    _channel = _client
        .channel('matchmaking_$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'matches',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'red_player_id',
            value: userId,
          ),
          callback: (payload) {
            final row = payload.newRecord;
            if (row.isEmpty) return;
            final match = OnlineMatch(
              id: row['id'] as String,
              redPlayerId: userId,
              blackPlayerId: row['black_player_id'] as String,
              redPlayerName: playerName,
              blackPlayerName: row['black_player_name'] as String,
              localColor: PieceColor.red,
            );
            controller
              ..add(match)
              ..close();
          },
        )
        .subscribe();

    return controller.stream;
  }

  @override
  Future<void> cancelMatchmaking() async {
    final entryId = _queueEntryId;
    if (entryId != null) {
      try {
        await _client
            .from('matchmaking_queue')
            .update({'status': 'cancelled'})
            .eq('id', entryId);
      } catch (e) {
        developer.log('cancelMatchmaking error: $e', name: 'matchmaking');
      }
      _queueEntryId = null;
    }
    await _channel?.unsubscribe();
    _channel = null;
  }
}
