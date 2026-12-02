import 'package:flutter_test/flutter_test.dart';
import 'package:gomoku5/app_services.dart';
import 'package:gomoku5/game/board.dart';
import 'package:gomoku5/profile/stats_store.dart';
import 'package:gomoku5/services/online_backend.dart';
import 'package:gomoku5/settings/settings_controller.dart';
import 'package:gomoku5/ui/board_painter.dart';
import 'package:gomoku5/ui/game_screen.dart';
import 'package:gomoku5/ui/online_game_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_online_backend.dart';

final _boardFinder = find.byWidgetPredicate(
  (widget) => widget is CustomPaint && widget.painter is BoardPainter,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    audioService.applySettings(
      const AppSettings(soundEnabled: false, musicEnabled: false),
    );
  });

  testWidgets('победа над ИИ записывается один раз со сложностью из настроек', (
    tester,
  ) async {
    final store = StatsStore();
    final controller = SettingsController();
    addTearDown(controller.dispose);
    await controller.setDifficulty(AiDifficulty.easy);

    final almostWon = GameState();
    for (var x = 0; x < 4; x++) {
      almostWon.place((x, 0));
      almostWon.place((x, 3));
    }
    await _pumpLocalGame(
      tester,
      controller: controller,
      store: store,
      initialState: almostWon,
    );

    await _tapCell(tester, (4, 0));
    expect(_painter(tester).state.winner, Player.black);

    var stats = await store.load();
    expect(stats.aiWinsFor(AiDifficulty.easy), 1);
    expect(stats.aiLossesFor(AiDifficulty.easy), 0);
    expect(stats.totalGames, 1);
    expect(stats.totalMoves, 9);
    expect(stats.lastGameAt, isNotNull);

    await tester.tap(find.byTooltip('Отменить ход'));
    await tester.pump();
    await _tapCell(tester, (4, 0));
    expect(_painter(tester).state.winner, Player.black);

    stats = await store.load();
    expect(stats.aiWinsFor(AiDifficulty.easy), 1);
    expect(stats.totalGames, 1);
    expect(stats.totalMoves, 9);
  });

  testWidgets('поражение от ИИ записывается как поражение', (tester) async {
    final store = StatsStore();
    final controller = SettingsController();
    addTearDown(controller.dispose);
    await controller.setDifficulty(AiDifficulty.hard);

    final almostLost = GameState();
    for (var x = 0; x < 4; x++) {
      almostLost.place((x, 3));
      almostLost.place((x, 0));
    }
    await _pumpLocalGame(
      tester,
      controller: controller,
      store: store,
      initialState: almostLost,
    );

    await _tapCell(tester, (5, -4));
    await _waitForAi(tester);

    expect(_painter(tester).state.winner, Player.white);
    final stats = await store.load();
    expect(stats.aiLossesFor(AiDifficulty.hard), 1);
    expect(stats.aiWinsFor(AiDifficulty.hard), 0);
    expect(stats.totalGames, 1);
  });

  testWidgets('режим двух игроков не пишет статистику', (tester) async {
    final store = StatsStore();
    await _pumpLocalGame(tester, store: store, mode: GameMode.twoPlayers);

    for (var x = 0; x < 4; x++) {
      await _tapCell(tester, (x, 0));
      await _tapCell(tester, (x, 1));
    }
    await _tapCell(tester, (4, 0));
    expect(_painter(tester).state.winner, Player.black);

    final stats = await store.load();
    expect(stats.totalGames, 0);
    expect(stats.totalMoves, 0);
  });

  testWidgets('онлайн-победа записывается один раз по цвету игрока', (
    tester,
  ) async {
    final store = StatsStore();
    final backend = await _pumpOnlineGame(tester, store: store);

    backend.emitGame(_finishedOnlineGame());
    await tester.pumpAndSettle();

    var stats = await store.load();
    expect(stats.onlineWins, 1);
    expect(stats.onlineLosses, 0);
    expect(stats.totalGames, 1);
    expect(stats.totalMoves, 9);
    expect(stats.lastGameAt, isNotNull);

    backend.emitGame(_finishedOnlineGame());
    await tester.pumpAndSettle();

    stats = await store.load();
    expect(stats.onlineWins, 1);
    expect(stats.totalGames, 1);
  });

  testWidgets('онлайн-поражение записывается как поражение', (tester) async {
    final store = StatsStore();
    final backend = await _pumpOnlineGame(
      tester,
      store: store,
      currentUid: 'opponent',
    );

    backend.emitGame(_finishedOnlineGame());
    await tester.pumpAndSettle();

    final stats = await store.load();
    expect(stats.onlineLosses, 1);
    expect(stats.onlineWins, 0);
  });
}

Future<void> _pumpLocalGame(
  WidgetTester tester, {
  SettingsController? controller,
  StatsStore? store,
  GameMode mode = GameMode.ai,
  GameState? initialState,
}) async {
  _useLargeView(tester);
  final settings = controller ?? SettingsController();
  if (controller == null) addTearDown(settings.dispose);
  await tester.pumpWidget(
    SettingsScope(
      controller: settings,
      child: MaterialApp(
        home: GameScreen(mode: mode, statsStore: store, initialState: initialState),
      ),
    ),
  );
  await tester.pump();
}

Future<FakeOnlineBackend> _pumpOnlineGame(
  WidgetTester tester, {
  required StatsStore store,
  String currentUid = 'me',
}) async {
  _useLargeView(tester);
  final backend = FakeOnlineBackend();
  addTearDown(backend.close);
  final settings = SettingsController();
  addTearDown(settings.dispose);
  await tester.pumpWidget(
    SettingsScope(
      controller: settings,
      child: MaterialApp(
        home: OnlineGameScreen(
          gameId: 'game-1',
          backend: backend,
          currentUid: currentUid,
          statsStore: store,
        ),
      ),
    ),
  );
  await tester.pump();
  return backend;
}

OnlineGame _finishedOnlineGame() {
  return OnlineGame(
    id: 'game-1',
    players: const ['me', 'opponent'],
    nicknames: const {'me': 'Игрок', 'opponent': 'Соперник'},
    currentPlayer: Player.white,
    moves: const [
      (-2, 0),
      (5, -4),
      (-1, 0),
      (5, -3),
      (0, 0),
      (5, -2),
      (1, 0),
      (5, -1),
      (2, 0),
    ],
    active: false,
  );
}

void _useLargeView(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(1000, 900);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
}

BoardPainter _painter(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(_boardFinder);
  return paint.painter! as BoardPainter;
}

Future<void> _tapCell(WidgetTester tester, Pos position) async {
  final board = _painter(tester);
  final world = Offset(position.$1.toDouble(), position.$2.toDouble());
  final point =
      tester.getRect(_boardFinder).topLeft + board.offset + world * board.scale;
  await tester.tapAt(point);
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _waitForAi(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 4500)),
  );
  await tester.pump();
}
