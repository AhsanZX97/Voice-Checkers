import 'package:voice_checkers/features/match/domain/checkers/piece.dart';

/// The result of a successful matchmaking operation.
///
/// Carries enough information to start an online [GameController] and
/// identify which side the local device is playing.
class OnlineMatch {
  const OnlineMatch({
    required this.id,
    required this.redPlayerId,
    required this.blackPlayerId,
    required this.redPlayerName,
    required this.blackPlayerName,
    required this.localColor,
  });

  /// Supabase matches.id
  final String id;

  final String redPlayerId;
  final String blackPlayerId;
  final String redPlayerName;
  final String blackPlayerName;

  /// The color this device is playing.
  final PieceColor localColor;
}
