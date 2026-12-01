import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gomoku5/game/board.dart';
import 'package:gomoku5/settings/app_settings.dart';
import 'package:gomoku5/ui/board/ai_worker.dart';

void main() {
  test('лёгкий ИИ возвращает допустимый ход', () {
    final state = GameState()
      ..place((0, 0))
      ..place((1, 0));
    final request = AiRequest.fromState(state, difficulty: AiDifficulty.easy);

    final move = findAiMove(request);

    expect(state.stones.containsKey(move), isFalse);
  });

  test('случайный ход лёгкого ИИ ставится рядом с существующими камнями', () {
    final state = GameState()
      ..place((0, 0))
      ..place((5, 5));
    final random = Random(7);

    for (var i = 0; i < 20; i++) {
      final move = randomCandidateForEasy(state, random);
      expect(state.stones.containsKey(move), isFalse);
      final nearStone = state.stones.keys.any(
        (stone) =>
            (stone.$1 - move.$1).abs() <= 1 && (stone.$2 - move.$2).abs() <= 1,
      );
      expect(nearStone, isTrue);
    }
  });

  test('на пустой доске случайный ход лёгкого ИИ идёт в центр', () {
    expect(randomCandidateForEasy(GameState(), Random(1)), (0, 0));
  });
}
