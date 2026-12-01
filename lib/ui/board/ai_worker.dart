import 'dart:math';

import '../../game/ai.dart';
import '../../game/board.dart';
import '../../settings/app_settings.dart';

class AiRequest {
  AiRequest.fromState(GameState state, {required this.difficulty})
    : stones = Map<Pos, Player>.of(state.stones),
      history = List<Pos>.of(state.history),
      current = state.current;

  final Map<Pos, Player> stones;
  final List<Pos> history;
  final Player current;
  final AiDifficulty difficulty;
}

Pos findAiMove(AiRequest request) {
  final state = GameState()
    ..stones.addAll(request.stones)
    ..history.addAll(request.history)
    ..current = request.current;
  if (request.difficulty == AiDifficulty.easy) {
    final random = Random();
    if (random.nextDouble() < 0.45) {
      return randomCandidateForEasy(state, random);
    }
    return GomokuAi(
      maxDepth: 1,
      branching: 4,
      timeBudget: const Duration(milliseconds: 120),
    ).findBestMove(state);
  }
  final ai = request.difficulty == AiDifficulty.hard
      ? GomokuAi(
          maxDepth: 5,
          branching: 12,
          timeBudget: const Duration(seconds: 3),
        )
      : GomokuAi();
  return ai.findBestMove(state);
}

Pos randomCandidateForEasy(GameState state, Random random) {
  final candidates = <Pos>{};
  for (final position in state.stones.keys) {
    for (var dx = -1; dx <= 1; dx++) {
      for (var dy = -1; dy <= 1; dy++) {
        final candidate = (position.$1 + dx, position.$2 + dy);
        if (!state.stones.containsKey(candidate)) candidates.add(candidate);
      }
    }
  }
  if (candidates.isEmpty) return (0, 0);
  final list = candidates.toList(growable: false);
  return list[random.nextInt(list.length)];
}
