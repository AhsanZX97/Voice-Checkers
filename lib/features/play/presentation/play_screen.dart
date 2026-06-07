import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voice_checkers/features/cpu/domain/cpu_player.dart';
import 'package:voice_checkers/features/match/domain/game_controller.dart';
import 'package:voice_checkers/features/match/domain/match_args.dart';
import 'package:voice_checkers/features/online/data/supabase_auth_service.dart';
import 'package:voice_checkers/features/online/data/supabase_matchmaking_service.dart';
import 'package:voice_checkers/features/online/domain/online_match.dart';
import 'package:voice_checkers/features/online/presentation/matchmaking_sheet.dart';
import 'package:voice_checkers/features/play/data/profile_repository.dart';

/// The launch screen: shows the player's name and mode selection buttons.
class PlayScreen extends StatefulWidget {
  const PlayScreen({super.key});

  @override
  State<PlayScreen> createState() => _PlayScreenState();
}

class _PlayScreenState extends State<PlayScreen> {
  final _repo = ProfileRepository();
  final _nameController = TextEditingController();
  bool _loading = true;
  bool _editing = false;

  @override
  void initState() {
    super.initState();
    _loadName();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadName() async {
    final name = await _repo.loadName();
    if (!mounted) return;
    setState(() {
      _nameController.text = name;
      _loading = false;
    });
  }

  Future<void> _saveName() async {
    final trimmed = _nameController.text.trim();
    if (trimmed.isEmpty) return;
    await _repo.saveName(trimmed);
    if (!mounted) return;
    setState(() => _editing = false);
  }

  void _startCpuGame(Difficulty difficulty) {
    context.go(
      '/match',
      extra: MatchArgs(
        redName: _nameController.text.trim(),
        blackName: 'CPU (${difficulty.name})',
        mode: GameMode.cpu,
        difficulty: difficulty,
      ),
    );
  }

  Future<void> _startOnlineGame() async {
    final playerName = _nameController.text.trim();
    final client = Supabase.instance.client;
    final auth = SupabaseAuthService(client: client);
    final matchmaking = SupabaseMatchmakingService(
      client: client,
      auth: auth,
    );

    if (!mounted) return;
    final match = await showModalBottomSheet<OnlineMatch>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => MatchmakingSheet(
        playerName: playerName,
        matchmakingService: matchmaking,
      ),
    );

    if (match != null && mounted) {
      context.go(
        '/match',
        extra: MatchArgs(
          redName: match.redPlayerName,
          blackName: match.blackPlayerName,
          mode: GameMode.online,
          onlineMatch: match,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Help button pinned to the top-right
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    icon: const Icon(Icons.help_outline),
                    tooltip: 'How to play',
                    onPressed: () => _showInstructions(context),
                  ),
                ),
                Text(
                  'Voice Checkers',
                  style: theme.textTheme.displayMedium?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Play checkers with your voice',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 40),
                _NameEditor(
                  controller: _nameController,
                  editing: _editing,
                  onEdit: () => setState(() => _editing = true),
                  onSave: _saveName,
                ),
                const SizedBox(height: 48),
                _ModeSection(
                  onCpuTap: () => _showDifficultyPicker(context),
                  onHumanTap: _startOnlineGame,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showInstructions(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _InstructionsSheet(),
    );
  }

  Future<void> _showDifficultyPicker(BuildContext context) async {
    final diff = await showModalBottomSheet<Difficulty>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _DifficultyPicker(),
    );
    if (diff != null) _startCpuGame(diff);
  }
}

class _NameEditor extends StatelessWidget {
  const _NameEditor({
    required this.controller,
    required this.editing,
    required this.onEdit,
    required this.onSave,
  });

  final TextEditingController controller;
  final bool editing;
  final VoidCallback onEdit;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (editing) {
      return Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              style: theme.textTheme.titleLarge,
              decoration: const InputDecoration(
                labelText: 'Your name',
                border: OutlineInputBorder(),
              ),
              onSubmitted: (_) => onSave(),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(onPressed: onSave, child: const Text('Save')),
        ],
      );
    }

    return GestureDetector(
      onTap: onEdit,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              controller.text,
              style: theme.textTheme.titleLarge?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.edit_outlined,
              size: 18,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeSection extends StatelessWidget {
  const _ModeSection({
    required this.onCpuTap,
    required this.onHumanTap,
  });

  final VoidCallback onCpuTap;
  final VoidCallback onHumanTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ModeButton(
          icon: Icons.computer,
          label: '1v1 CPU',
          subtitle: 'Play against AI',
          onTap: onCpuTap,
          primary: true,
        ),
        const SizedBox(height: 16),
        _ModeButton(
          icon: Icons.people_alt_outlined,
          label: '1v1 Human',
          subtitle: 'Play online via matchmaking',
          onTap: onHumanTap,
          primary: false,
        ),
      ],
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
    required this.primary,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      elevation: primary ? 4 : 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: primary ? scheme.primaryContainer : scheme.surfaceContainerHigh,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Icon(
                icon,
                size: 36,
                color: primary
                    ? scheme.onPrimaryContainer
                    : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: primary
                          ? scheme.onPrimaryContainer
                          : scheme.onSurface,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: primary
                          ? scheme.onPrimaryContainer.withAlpha(180)
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Icon(
                Icons.chevron_right,
                color: primary
                    ? scheme.onPrimaryContainer
                    : scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DifficultyPicker extends StatelessWidget {
  const _DifficultyPicker();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Choose Difficulty',
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          ...Difficulty.values.map(
            (d) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(d),
                child: Text(
                  _difficultyLabel(d),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  String _difficultyLabel(Difficulty d) => switch (d) {
        Difficulty.easy => 'Easy',
        Difficulty.medium => 'Medium',
        Difficulty.hard => 'Hard',
      };
}

class _InstructionsSheet extends StatelessWidget {
  const _InstructionsSheet();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, scrollController) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        child: ListView(
          controller: scrollController,
          children: [
            // drag handle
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
            const SizedBox(height: 20),
            Text(
              'How to Play',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: scheme.primary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            _InfoCard(
              icon: Icons.emoji_flags_outlined,
              iconColor: scheme.primary,
              title: 'Goal',
              body:
                  'Capture all of your opponent\'s pieces — or leave them with no legal moves — to win.',
            ),
            const SizedBox(height: 12),
            _InfoCard(
              icon: Icons.open_with,
              iconColor: scheme.tertiary,
              title: 'Moving',
              body:
                  'Men move diagonally forward one square. Kings (crowned pieces) move diagonally in any direction.',
            ),
            const SizedBox(height: 12),
            _InfoCard(
              icon: Icons.close,
              iconColor: Colors.red.shade400,
              title: 'Capturing',
              body:
                  'Jump over an opponent\'s piece to capture it. Capturing is mandatory when available. Chain multiple jumps in one turn if possible.',
            ),
            const SizedBox(height: 12),
            _InfoCard(
              icon: Icons.workspace_premium_outlined,
              iconColor: Colors.amber.shade600,
              title: 'Becoming a King',
              body:
                  'Reach the far end of the board and your piece is crowned a king — the app will say "King me!"',
            ),
            const SizedBox(height: 20),
            _SectionHeader(label: 'Voice Commands', scheme: scheme),
            const SizedBox(height: 12),
            _InfoCard(
              icon: Icons.mic,
              iconColor: scheme.primary,
              title: 'Say the move',
              body: 'Speak the square you\'re moving from and where you\'re going.',
            ),
            const SizedBox(height: 12),
            _VoiceExamplesCard(scheme: scheme, theme: theme),
            const SizedBox(height: 20),
            _SectionHeader(label: 'Board Layout', scheme: scheme),
            const SizedBox(height: 12),
            _InfoCard(
              icon: Icons.grid_on,
              iconColor: scheme.secondary,
              title: 'Coordinates',
              body:
                  'Files run a–h left to right. Ranks run 1–8 bottom to top. Red starts at the bottom (ranks 1–3), black at the top (ranks 6–8).',
            ),
            const SizedBox(height: 12),
            _MiniBoard(scheme: scheme),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label, required this.scheme});
  final String label;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Divider(color: scheme.outlineVariant)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: scheme.onSurfaceVariant,
                  letterSpacing: 0.8,
                ),
          ),
        ),
        Expanded(child: Divider(color: scheme.outlineVariant)),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withAlpha(28),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VoiceExamplesCard extends StatelessWidget {
  const _VoiceExamplesCard({required this.scheme, required this.theme});
  final ColorScheme scheme;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    const examples = [
      ('Standard', '"C3 to D4"'),
      ('NATO phonetic', '"Charlie three to Delta four"'),
      ('Spoken numbers', '"B ate to C seven"'),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Examples',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          ...examples.map(
            ((String, String) ex) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 120,
                    child: Text(
                      ex.$1,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer.withAlpha(120),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        ex.$2,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onPrimaryContainer,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A tiny 4×4 board diagram showing starting positions.
class _MiniBoard extends StatelessWidget {
  const _MiniBoard({required this.scheme});
  final ColorScheme scheme;

  static const _size = 4;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          _LegendRow(scheme: scheme),
          const SizedBox(height: 12),
          AspectRatio(
            aspectRatio: 1,
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: _size,
                mainAxisSpacing: 2,
                crossAxisSpacing: 2,
              ),
              itemCount: _size * _size,
              itemBuilder: (_, index) {
                final row = index ~/ _size;
                final col = index % _size;
                final isDark = (row + col) % 2 == 1;
                // Black pieces in first row on dark squares
                final hasBlack = row == 0 && isDark;
                // Red pieces in last row on dark squares
                final hasRed = row == _size - 1 && isDark;

                return Container(
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF7B4F28)
                        : const Color(0xFFF0D9B5),
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: hasBlack || hasRed
                      ? Center(
                          child: FractionallySizedBox(
                            widthFactor: 0.65,
                            heightFactor: 0.65,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: hasRed
                                    ? const Color(0xFFD32F2F)
                                    : const Color(0xFF212121),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withAlpha(80),
                                    blurRadius: 3,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      : null,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({required this.scheme});
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(
          color: scheme.onSurfaceVariant,
        );
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _dot(const Color(0xFF212121)),
        const SizedBox(width: 6),
        Text('Black  (top)', style: style),
        const SizedBox(width: 24),
        _dot(const Color(0xFFD32F2F)),
        const SizedBox(width: 6),
        Text('Red  (you)', style: style),
      ],
    );
  }

  Widget _dot(Color color) => Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      );
}

