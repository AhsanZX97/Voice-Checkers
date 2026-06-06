import 'package:flutter/material.dart';
import 'package:voice_checkers/features/match/domain/checkers/piece.dart';
import 'package:voice_checkers/features/match/domain/checkers/position.dart';
import 'package:voice_checkers/features/match/presentation/widgets/piece_widget.dart';

/// A single square on the checkers board.
class SquareWidget extends StatelessWidget {
  const SquareWidget({
    super.key,
    required this.position,
    required this.piece,
    required this.isDark,
    required this.isSelected,
    required this.isLegalTarget,
    required this.onTap,
  });

  final Position position;
  final Piece? piece;
  final bool isDark;
  final bool isSelected;
  final bool isLegalTarget;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Color bg;
    if (isSelected) {
      bg = scheme.primaryContainer;
    } else if (isLegalTarget) {
      bg = scheme.tertiaryContainer;
    } else if (isDark) {
      bg = const Color(0xFF6D4C41);
    } else {
      bg = const Color(0xFFEFEBE9);
    }

    return GestureDetector(
      onTap: onTap,
      child: Semantics(
        label: position.toAlgebraic(),
        button: piece != null || isLegalTarget,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          color: bg,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (isLegalTarget && piece == null)
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: scheme.tertiary.withAlpha(180),
                  ),
                ),
              if (piece != null)
                LayoutBuilder(
                  builder: (_, constraints) => PieceWidget(
                    piece: piece!,
                    size: constraints.maxWidth * 0.78,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
