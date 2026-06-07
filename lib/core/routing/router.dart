import 'package:go_router/go_router.dart';
import 'package:voice_checkers/features/match/domain/match_args.dart';
import 'package:voice_checkers/features/match/presentation/match_screen.dart';
import 'package:voice_checkers/features/play/presentation/play_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const PlayScreen(),
    ),
    GoRoute(
      path: '/match',
      builder: (context, state) {
        final args = state.extra! as MatchArgs;
        return MatchScreen(
          redName: args.redName,
          blackName: args.blackName,
          mode: args.mode,
          difficulty: args.difficulty,
          onlineMatch: args.onlineMatch,
        );
      },
    ),
  ],
);
