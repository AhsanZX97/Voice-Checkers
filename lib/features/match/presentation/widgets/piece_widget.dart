import 'package:flutter/material.dart';
import 'package:voice_checkers/features/match/domain/checkers/piece.dart';

/// Renders a single checkers piece.
class PieceWidget extends StatelessWidget {
  const PieceWidget({super.key, required this.piece, this.size = 40});

  final Piece piece;
  final double size;

  @override
  Widget build(BuildContext context) {
    final isRed = piece.color == PieceColor.red;
    final isKing = piece.kind == PieceKind.king;

    final baseColor = isRed ? const Color(0xFFD32F2F) : const Color(0xFF212121);
    final highlightColor =
        isRed ? const Color(0xFFEF5350) : const Color(0xFF424242);
    final borderColor =
        isRed ? const Color(0xFFB71C1C) : const Color(0xFF000000);

    return Semantics(
      label: '${piece.color.name} ${piece.kind.name}',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [highlightColor, baseColor],
            center: const Alignment(-0.3, -0.3),
          ),
          border: Border.all(color: borderColor, width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(100),
              blurRadius: 4,
              offset: const Offset(2, 2),
            ),
          ],
        ),
        child: isKing
            ? Icon(
                Icons.star,
                size: size * 0.45,
                color: Colors.amber.shade300,
              )
            : null,
      ),
    );
  }
}
