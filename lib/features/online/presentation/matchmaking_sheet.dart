import 'dart:async';

import 'package:flutter/material.dart';
import 'package:voice_checkers/features/online/domain/matchmaking_service.dart';
import 'package:voice_checkers/features/online/domain/online_match.dart';

/// A modal bottom sheet that searches for an online opponent.
///
/// Pops with an [OnlineMatch] once an opponent is found, or with null if the
/// user cancels or an error occurs.
class MatchmakingSheet extends StatefulWidget {
  const MatchmakingSheet({
    super.key,
    required this.playerName,
    required this.matchmakingService,
  });

  final String playerName;
  final MatchmakingService matchmakingService;

  @override
  State<MatchmakingSheet> createState() => _MatchmakingSheetState();
}

class _MatchmakingSheetState extends State<MatchmakingSheet> {
  StreamSubscription<OnlineMatch>? _sub;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startMatchmaking();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _startMatchmaking() {
    _sub = widget.matchmakingService
        .findOrCreateMatch(widget.playerName)
        .listen(
      (match) {
        if (mounted) Navigator.of(context).pop(match);
      },
      onError: (Object e) {
        if (mounted) setState(() => _error = e.toString());
      },
    );
  }

  Future<void> _cancel() async {
    await _sub?.cancel();
    _sub = null;
    await widget.matchmakingService.cancelMatchmaking();
    if (mounted) Navigator.of(context).pop(null);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 24),
            if (_error != null) ...[
              Icon(Icons.error_outline, color: scheme.error, size: 48),
              const SizedBox(height: 12),
              Text(
                'Connection error',
                style: theme.textTheme.titleMedium
                    ?.copyWith(color: scheme.error),
              ),
              const SizedBox(height: 8),
              Text(
                _error!,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
            ] else ...[
              const SizedBox(
                width: 56,
                height: 56,
                child: CircularProgressIndicator(strokeWidth: 3),
              ),
              const SizedBox(height: 20),
              Text(
                'Looking for opponent…',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'Playing as ${widget.playerName}',
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
            const SizedBox(height: 28),
            OutlinedButton(
              onPressed: _cancel,
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }
}
