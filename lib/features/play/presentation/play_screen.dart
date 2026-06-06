import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:voice_checkers/features/cpu/domain/cpu_player.dart';
import 'package:voice_checkers/features/match/domain/game_controller.dart';
import 'package:voice_checkers/features/match/domain/match_args.dart';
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

  void _startHotseatGame() {
    context.go(
      '/match',
      extra: MatchArgs(
        redName: _nameController.text.trim(),
        blackName: 'Player 2',
        mode: GameMode.hotseat,
      ),
    );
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
                const SizedBox(height: 16),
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
                  onHumanTap: _startHotseatGame,
                ),
              ],
            ),
          ),
        ),
      ),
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
          subtitle: 'Pass & play locally',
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

