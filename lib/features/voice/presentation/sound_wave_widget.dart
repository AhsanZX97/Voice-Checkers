import 'dart:math';
import 'package:flutter/material.dart';

/// Five vertical bars whose heights track the microphone input level.
///
/// [level] is a normalised value 0.0–1.0 (0 = silence, 1 = loud).
/// When [level] is 0 the bars show a subtle idle shimmer so the user
/// knows the mic is open even in a quiet room.
class SoundWaveWidget extends StatefulWidget {
  const SoundWaveWidget({
    super.key,
    required this.level,
    this.barCount = 5,
    this.width = 36,
    this.height = 24,
    this.color,
  });

  final double level;
  final int barCount;
  final double width;
  final double height;
  final Color? color;

  @override
  State<SoundWaveWidget> createState() => _SoundWaveWidgetState();
}

class _SoundWaveWidgetState extends State<SoundWaveWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _idle;

  // Phase offsets so the idle shimmer staggers across bars.
  late final List<double> _phases;

  @override
  void initState() {
    super.initState();
    final rng = Random(42);
    _phases = List.generate(
      widget.barCount,
      (_) => rng.nextDouble() * 2 * pi,
    );
    _idle = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _idle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? Theme.of(context).colorScheme.primary;

    return AnimatedBuilder(
      animation: _idle,
      builder: (_, _) {
        final t = _idle.value * 2 * pi;
        return SizedBox(
          width: widget.width,
          height: widget.height,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: List.generate(widget.barCount, (i) {
              // When voice is active: bar height = level * a per-bar weight.
              // The weight creates a natural arch shape (centre bars taller).
              final arch = sin(pi * (i + 1) / (widget.barCount + 1));
              final voiceHeight = widget.level * arch;

              // Idle shimmer: small sine wave even at zero level.
              final idleHeight = 0.15 * sin(t + _phases[i]) * 0.5 + 0.5;

              final fraction =
                  widget.level > 0.05 ? voiceHeight : idleHeight * 0.3;

              final barH = (fraction * widget.height).clamp(
                2.0,
                widget.height,
              );

              return AnimatedContainer(
                duration: const Duration(milliseconds: 60),
                width: (widget.width / widget.barCount) * 0.55,
                height: barH,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(4),
                ),
              );
            }),
          ),
        );
      },
    );
  }
}
