import 'package:flutter_test/flutter_test.dart';
import 'package:gomoku5/game/board.dart';
import 'package:gomoku5/profile/stats_store.dart';
import 'package:gomoku5/settings/settings_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('новая статистика нулевая', () async {
    final stats = await StatsStore().load();

    expect(stats.totalGames, 0);
    expect(stats.onlineWins, 0);
    expect(stats.onlineLosses, 0);
    expect(stats.totalMoves, 0);
    expect(stats.lastGameAt, isNull);
    for (final difficulty in AiDifficulty.values) {
      expect(stats.aiWinsFor(difficulty), 0);
      expect(stats.aiLossesFor(difficulty), 0);
    }
  });

  test('победа против ИИ пишется в разрез своей сложности', () async {
    final stats = await StatsStore().recordAiGame(
      difficulty: AiDifficulty.hard,
      won: true,
      moves: 23,
    );

    expect(stats.aiWinsFor(AiDifficulty.hard), 1);
    expect(stats.aiLossesFor(AiDifficulty.hard), 0);
    expect(stats.aiWinsFor(AiDifficulty.easy), 0);
    expect(stats.aiWinsFor(AiDifficulty.medium), 0);
    expect(stats.totalGames, 1);
    expect(stats.totalMoves, 23);
  });

  test('поражение против ИИ пишется в разрез своей сложности', () async {
    final stats = await StatsStore().recordAiGame(
      difficulty: AiDifficulty.medium,
      won: false,
      moves: 17,
    );

    expect(stats.aiLossesFor(AiDifficulty.medium), 1);
    expect(stats.aiWinsFor(AiDifficulty.medium), 0);
    expect(stats.totalGames, 1);
  });

  test('онлайн-игры пишутся в онлайн-счётчики', () async {
    final store = StatsStore();
    await store.recordOnlineGame(gameId: 'g1', won: true, moves: 21);
    final stats = await store.recordOnlineGame(gameId: 'g2', won: false, moves: 15);

    expect(stats.onlineWins, 1);
    expect(stats.onlineLosses, 1);
    expect(stats.totalGames, 2);
    expect(stats.totalMoves, 36);
  });

  test('повторная запись той же онлайн-партии игнорируется', () async {
    final store = StatsStore();
    await store.recordOnlineGame(gameId: 'g1', won: true, moves: 21);
    final stats = await store.recordOnlineGame(gameId: 'g1', won: true, moves: 21);

    expect(stats.onlineWins, 1);
    expect(stats.totalGames, 1);
    expect(stats.totalMoves, 21);
  });

  test('ходы суммируются, дата последней игры обновляется', () async {
    final store = StatsStore();
    await store.recordAiGame(
      difficulty: AiDifficulty.easy,
      won: true,
      moves: 12,
      at: DateTime(2026, 11, 30, 10),
    );
    final stats = await store.recordOnlineGame(
      gameId: 'g1',
      won: false,
      moves: 30,
      at: DateTime(2026, 12, 2, 15, 30),
    );

    expect(stats.totalMoves, 42);
    expect(stats.lastGameAt, DateTime(2026, 12, 2, 15, 30));
  });

  test('статистика сохраняется между экземплярами store', () async {
    await StatsStore().recordAiGame(
      difficulty: AiDifficulty.medium,
      won: true,
      moves: 9,
    );

    final restored = await StatsStore().load();
    expect(restored.aiWinsFor(AiDifficulty.medium), 1);
    expect(restored.totalGames, 1);
    expect(restored.totalMoves, 9);
    expect(restored.lastGameAt, isNotNull);
  });

  group('statsOutcomeForGame', () {
    test('победа чёрных в партии против ИИ — победа игрока', () {
      final state = _stateWithBlackWin();
      final outcome = statsOutcomeForGame(
        state,
        vsAi: true,
        localColor: Player.black,
      );

      expect(outcome, isNotNull);
      expect(outcome!.vsAi, isTrue);
      expect(outcome.won, isTrue);
      expect(outcome.moves, state.history.length);
    });

    test('победа белых в партии против ИИ — поражение игрока', () {
      final outcome = statsOutcomeForGame(
        _stateWithWhiteWin(),
        vsAi: true,
        localColor: Player.black,
      );

      expect(outcome, isNotNull);
      expect(outcome!.won, isFalse);
    });

    test('онлайн-исход считается от цвета локального игрока', () {
      final state = _stateWithWhiteWin();
      final won = statsOutcomeForGame(
        state,
        vsAi: false,
        localColor: Player.white,
      );
      final lost = statsOutcomeForGame(
        state,
        vsAi: false,
        localColor: Player.black,
      );

      expect(won!.won, isTrue);
      expect(lost!.won, isFalse);
    });

    test('партия двух игроков на одном устройстве не даёт исхода', () {
      expect(
        statsOutcomeForGame(_stateWithBlackWin(), vsAi: false),
        isNull,
      );
    });

    test('незавершённая партия не даёт исхода', () {
      expect(
        statsOutcomeForGame(GameState(), vsAi: true, localColor: Player.black),
        isNull,
      );
    });
  });
}

GameState _stateWithBlackWin() {
  final state = GameState();
  for (var x = 0; x < 4; x++) {
    state.place((x, 0));
    state.place((x, 5));
  }
  state.place((4, 0));
  return state;
}

GameState _stateWithWhiteWin() {
  final state = GameState();
  for (var y = 0; y < 4; y++) {
    state.place((0, y));
    state.place((y, 5));
  }
  state.place((10, 10));
  state.place((4, 5));
  return state;
}
