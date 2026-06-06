import 'package:flutter/material.dart';
import 'package:voice_checkers/features/match/domain/checkers/game_state.dart';
import 'package:voice_checkers/features/match/domain/checkers/position.dart';
import 'package:voice_checkers/features/match/domain/game_controller.dart';
import 'package:voice_checkers/features/match/presentation/widgets/square_widget.dart';

/// The 8×8 checkers board with rank (1–8) and file (a–h) annotations.
class BoardWidget extends StatelessWidget {
  const BoardWidget({super.key, required this.controller});

  final GameController controller;

  static const _labelSize = 16.0;
  static const _files = 'abcdefgh';

  @override
  Widget build(BuildContext context) {
    final highlighted = controller.highlightedMoves.map((m) => m.to).toSet();
    final state = controller.state;
    final selected = controller.selected;
    final labelStyle = _labelStyle(context);

    return AspectRatio(
      aspectRatio: 1,
      child: Column(
        children: [
          // ── Board row: rank labels + grid ──────────────────────────────
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Rank labels (8 → 1, top to bottom)
                SizedBox(
                  width: _labelSize,
                  child: Column(
                    children: List.generate(8, (row) {
                      final rank = 8 - row;
                      return Expanded(
                        child: Center(
                          child: Text('$rank', style: labelStyle),
                        ),
                      );
                    }),
                  ),
                ),
                // Board grid
                Expanded(
                  child: _BoardGrid(
                    state: state,
                    selected: selected,
                    highlighted: highlighted,
                    controller: controller,
                  ),
                ),
              ],
            ),
          ),
          // ── File labels (a → h, left to right) ─────────────────────────
          SizedBox(
            height: _labelSize,
            child: Row(
              children: [
                const SizedBox(width: _labelSize), // corner spacer
                Expanded(
                  child: Row(
                    children: List.generate(8, (col) {
                      return Expanded(
                        child: Center(
                          child: Text(_files[col], style: labelStyle),
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  TextStyle _labelStyle(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return TextStyle(
      fontSize: 10,
      fontWeight: FontWeight.w600,
      color: scheme.onSurfaceVariant,
      height: 1,
    );
  }
}

class _BoardGrid extends StatelessWidget {
  const _BoardGrid({
    required this.state,
    required this.selected,
    required this.highlighted,
    required this.controller,
  });

  final GameState state;
  final Position? selected;
  final Set<Position> highlighted;
  final GameController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(
          color: Theme.of(context).colorScheme.outline,
          width: 2,
        ),
        borderRadius: BorderRadius.circular(4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(60),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 8,
          ),
          itemCount: 64,
          itemBuilder: (_, index) {
            final row = index ~/ 8;
            final col = index % 8;
            final pos = Position(row, col);
            final isDark = (row + col) % 2 == 1;
            final piece = state.board.at(pos);

            return SquareWidget(
              position: pos,
              piece: piece,
              isDark: isDark,
              isSelected: selected == pos,
              isLegalTarget: highlighted.contains(pos),
              onTap: () => controller.selectSquare(pos),
            );
          },
        ),
      ),
    );
  }
}
