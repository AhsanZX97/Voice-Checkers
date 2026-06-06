import 'package:flutter/material.dart';
import 'package:voice_checkers/features/voice/presentation/audio_icon.dart';

/// Displays a player name with an optional audio icon.
class NamePlate extends StatelessWidget {
  const NamePlate({
    super.key,
    required this.name,
    required this.isActive,
    this.audioState = AudioState.idle,
    this.pieceColor,
  });

  final String name;
  final bool isActive;

  /// Which audio state to show for the audio icon.
  final AudioState audioState;

  /// Color dot for the player (null = no dot).
  final Color? pieceColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: isActive
            ? scheme.primaryContainer
            : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: isActive
            ? [
                BoxShadow(
                  color: scheme.primary.withAlpha(60),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : [],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (pieceColor != null) ...[
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: pieceColor,
                border: Border.all(
                  color: scheme.outline,
                  width: 1.5,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Text(
            name,
            style: theme.textTheme.titleMedium?.copyWith(
              color: isActive
                  ? scheme.onPrimaryContainer
                  : scheme.onSurfaceVariant,
              fontWeight:
                  isActive ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          if (isActive) ...[
            const SizedBox(width: 8),
            AudioIcon(state: audioState),
          ],
        ],
      ),
    );
  }
}
