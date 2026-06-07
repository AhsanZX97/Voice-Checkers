import 'package:voice_checkers/features/online/domain/online_match.dart';

/// Finds or creates an online match for the local player.
abstract interface class MatchmakingService {
  /// Streams exactly one [OnlineMatch] once an opponent is found.
  ///
  /// Either claims an existing waiting entry or inserts one and waits via
  /// Supabase Realtime. The stream closes after the first value.
  Stream<OnlineMatch> findOrCreateMatch(String playerName);

  /// Removes the local player's queue entry and unsubscribes from Realtime.
  ///
  /// Safe to call even if [findOrCreateMatch] was never started or already
  /// completed.
  Future<void> cancelMatchmaking();
}
