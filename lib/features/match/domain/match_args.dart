import 'package:voice_checkers/features/cpu/domain/cpu_player.dart';
import 'package:voice_checkers/features/match/domain/game_controller.dart';
import 'package:voice_checkers/features/online/domain/online_match.dart';

/// Arguments passed via go_router `extra` when navigating to /match.
class MatchArgs {
  const MatchArgs({
    required this.redName,
    required this.blackName,
    required this.mode,
    this.difficulty = Difficulty.medium,
    this.onlineMatch,
  });

  final String redName;
  final String blackName;
  final GameMode mode;
  final Difficulty difficulty;

  /// Non-null when [mode] is [GameMode.online].
  final OnlineMatch? onlineMatch;
}
