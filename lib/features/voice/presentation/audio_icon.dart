import 'package:flutter/material.dart';

/// The four states of the audio icon next to a name plate.
enum AudioState {
  idle,
  speaking,
  listening,
  error,
}

/// Animated audio icon shown next to the active player's name.
class AudioIcon extends StatefulWidget {
  const AudioIcon({super.key, required this.state});

  final AudioState state;

  @override
  State<AudioIcon> createState() => _AudioIconState();
}

class _AudioIconState extends State<AudioIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..repeat(reverse: true);
    _scale = Tween<double>(begin: 0.85, end: 1.15).animate(
      CurvedAnimation(parent: _pulse, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  bool get _isAnimating =>
      widget.state == AudioState.speaking ||
      widget.state == AudioState.listening;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (icon, color) = switch (widget.state) {
      AudioState.idle => (Icons.volume_up_outlined, scheme.onSurfaceVariant),
      AudioState.speaking => (Icons.volume_up, scheme.primary),
      AudioState.listening => (Icons.mic, scheme.tertiary),
      AudioState.error => (Icons.mic_off, scheme.error),
    };

    final iconWidget = Semantics(
      label: widget.state.name,
      child: Icon(icon, size: 20, color: color),
    );

    if (_isAnimating) {
      return ScaleTransition(scale: _scale, child: iconWidget);
    }
    return iconWidget;
  }
}
