import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voice_checkers/features/cpu/domain/cpu_player.dart';
import 'package:voice_checkers/features/match/domain/checkers/game_state.dart';
import 'package:voice_checkers/features/match/domain/checkers/move.dart';
import 'package:voice_checkers/features/match/domain/checkers/piece.dart';
import 'package:voice_checkers/features/match/domain/game_controller.dart';
import 'package:voice_checkers/features/match/presentation/widgets/board_widget.dart';
import 'package:voice_checkers/features/match/presentation/widgets/name_plate.dart';
import 'package:voice_checkers/features/online/data/supabase_game_sync_service.dart';
import 'package:voice_checkers/features/online/domain/online_match.dart';
import 'package:voice_checkers/features/voice/data/flutter_tts_announcer.dart';
import 'package:voice_checkers/features/voice/data/stt_speech_service.dart';
import 'package:voice_checkers/features/voice/presentation/audio_icon.dart';
import 'package:voice_checkers/features/voice/presentation/sound_wave_widget.dart';

/// The main game screen.
class MatchScreen extends StatefulWidget {
  const MatchScreen({
    super.key,
    required this.redName,
    required this.blackName,
    required this.mode,
    this.difficulty = Difficulty.medium,
    this.onlineMatch,
  });

  final String redName;
  final String blackName;
  final GameMode mode;
  final Difficulty difficulty;

  /// Non-null when [mode] is [GameMode.online].
  final OnlineMatch? onlineMatch;

  @override
  State<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends State<MatchScreen> {
  late final GameController _controller;
  late final CpuPlayer? _cpu;

  @override
  void initState() {
    super.initState();
    _cpu = widget.mode == GameMode.cpu
        ? CpuPlayer(difficulty: widget.difficulty)
        : null;

    final syncService = widget.mode == GameMode.online
        ? SupabaseGameSyncService(client: Supabase.instance.client)
        : null;

    _controller = GameController(
      redName: widget.redName,
      blackName: widget.blackName,
      mode: widget.mode,
      announcer: FlutterTtsAnnouncer(),
      speech: SttSpeechService(),
      localColor: widget.onlineMatch?.localColor,
      syncService: syncService,
      matchId: widget.onlineMatch?.id,
    );
    _controller.addListener(_onGameChange);
  }

  @override
  void dispose() {
    _controller.removeListener(_onGameChange);
    _controller.dispose();
    super.dispose();
  }

  void _onGameChange() {
    if (_controller.isOver && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showResultDialog());
      return;
    }
    // CPU plays black.
    if (widget.mode == GameMode.cpu &&
        _controller.state.status == GameStatus.blackToMove &&
        !_controller.isOver) {
      _doCpuMove();
    }
  }

  Future<void> _doCpuMove() async {
    if (_cpu == null) return;
    await Future.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;
    final state = _controller.state;
    final difficulty = widget.difficulty;
    final move = await compute(
      _cpuWorker,
      _CpuParams(state: state, difficulty: difficulty),
    );
    if (mounted) await _controller.submitMove(move);
  }

  void _showResultDialog() {
    if (!mounted) return;
    final winner = _controller.winner;
    final title = winner == null
        ? 'Draw!'
        : '${winner == PieceColor.red ? widget.redName : widget.blackName} wins!';

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: Text(title),
        actions: [
          // Online matches don't rematch — navigate back to lobby.
          if (widget.mode != GameMode.online)
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _controller.restart();
              },
              child: const Text('Rematch'),
            ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              context.go('/');
            },
            child: const Text('Back to Menu'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Voice Checkers'),
        actions: [
          IconButton(
            icon: const Icon(Icons.flag_outlined),
            tooltip: 'Resign',
            onPressed: () => _confirmResign(context),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) => _buildBody(context),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final status = _controller.state.status;
    final isRedTurn = status == GameStatus.redToMove;
    final isBlackTurn = status == GameStatus.blackToMove;

    // Human's turn: CPU→only when red moves; hotseat→always; online→local color.
    final bool isHumanTurn;
    switch (widget.mode) {
      case GameMode.cpu:
        isHumanTurn = !_controller.isOver && isRedTurn;
      case GameMode.online:
        final local = widget.onlineMatch?.localColor;
        isHumanTurn = !_controller.isOver &&
            ((local == PieceColor.red && isRedTurn) ||
                (local == PieceColor.black && isBlackTurn));
      case GameMode.hotseat:
        isHumanTurn = !_controller.isOver;
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            _buildNamePlate(
              name: widget.blackName,
              isActive: isBlackTurn,
              pieceColor: const Color(0xFF212121),
              audioState: _controller.topAudio,
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Center(
                child: BoardWidget(controller: _controller),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildNamePlate(
                    name: widget.redName,
                    isActive: isRedTurn,
                    pieceColor: const Color(0xFFD32F2F),
                    audioState: _controller.bottomAudio,
                  ),
                ),
                const SizedBox(width: 8),
                _MicButton(
                  controller: _controller,
                  enabled: isHumanTurn,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNamePlate({
    required String name,
    required bool isActive,
    required Color pieceColor,
    required AudioState audioState,
  }) {
    return NamePlate(
      name: name,
      isActive: isActive,
      audioState: audioState,
      pieceColor: pieceColor,
    );
  }

  Future<void> _confirmResign(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Resign?'),
        content: const Text('Are you sure you want to resign this game?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Resign'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    // Push resign to Supabase before navigating away.
    await _controller.resign();

    if (mounted) {
      // ignore: use_build_context_synchronously
      context.go('/');
    }
  }
}

class _MicButton extends StatelessWidget {
  const _MicButton({required this.controller, this.enabled = true});
  final GameController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final audio = controller.state.status == GameStatus.redToMove
        ? controller.bottomAudio
        : controller.topAudio;
    final isListening = audio == AudioState.listening;
    final color = Theme.of(context).colorScheme.onPrimary;

    return FloatingActionButton.small(
      heroTag: 'mic',
      onPressed: enabled
          ? (isListening ? controller.stopListening : controller.startListening)
          : null,
      tooltip: !enabled
          ? 'Mic off'
          : isListening
              ? 'Stop mic'
              : 'Tap to speak',
      child: isListening
          ? SoundWaveWidget(
              level: controller.soundLevel,
              width: 32,
              height: 20,
              color: color,
            )
          : Icon(enabled ? Icons.mic_none : Icons.mic_off),
    );
  }
}

class _CpuParams {
  const _CpuParams({required this.state, required this.difficulty});
  final GameState state;
  final Difficulty difficulty;
}

Move _cpuWorker(_CpuParams params) {
  final cpu = CpuPlayer(difficulty: params.difficulty);
  return cpu.chooseMove(params.state);
}
