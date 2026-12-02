import 'package:flutter_test/flutter_test.dart';
import 'package:gomoku5/profile/profile_store.dart';
import 'package:gomoku5/profile/stats_store.dart';
import 'package:gomoku5/services/update_service.dart';
import 'package:gomoku5/settings/settings_controller.dart';
import 'package:gomoku5/ui/home_screen.dart';
import 'package:gomoku5/ui/stats_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('экран показывает ник, счётчики по разрезам и итоги', (
    tester,
  ) async {
    final store = StatsStore();
    await store.recordAiGame(
      difficulty: AiDifficulty.easy,
      won: true,
      moves: 12,
      at: DateTime(2026, 12, 1, 10, 5),
    );
    await store.recordAiGame(
      difficulty: AiDifficulty.easy,
      won: false,
      moves: 20,
      at: DateTime(2026, 12, 1, 11),
    );
    await store.recordOnlineGame(
      gameId: 'g1',
      won: true,
      moves: 30,
      at: DateTime(2026, 12, 2, 15, 30),
    );
    await ProfileStore().saveNickname('Гроссмейстер');

    await tester.pumpWidget(MaterialApp(home: StatsScreen(store: store)));
    await tester.pumpAndSettle();

    expect(find.text('Гроссмейстер'), findsOneWidget);
    expect(find.text('Против ИИ · лёгкий'), findsOneWidget);
    expect(find.text('Против ИИ · средний'), findsOneWidget);
    expect(find.text('Против ИИ · сложный'), findsOneWidget);
    expect(find.text('Онлайн'), findsOneWidget);
    expect(find.text('Победы: 1 · Поражения: 1'), findsOneWidget);
    expect(find.text('Победы: 0 · Поражения: 0'), findsNWidgets(2));
    expect(find.text('Победы: 1 · Поражения: 0'), findsOneWidget);
    expect(find.text('Всего игр: 3'), findsOneWidget);
    expect(find.text('Всего ходов: 62'), findsOneWidget);
    expect(find.text('Последняя игра: 02.12.2026 15:30'), findsOneWidget);
  });

  testWidgets('без ника и игр показывает «Игрок» и прочерки', (tester) async {
    await tester.pumpWidget(MaterialApp(home: StatsScreen(store: StatsStore())));
    await tester.pumpAndSettle();

    expect(find.text('Игрок'), findsOneWidget);
    expect(find.text('Всего игр: 0'), findsOneWidget);
    expect(find.text('Всего ходов: 0'), findsOneWidget);
    expect(find.text('Последняя игра: —'), findsOneWidget);
  });

  testWidgets('кнопка «Статистика» на главном экране открывает экран', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1000, 1400);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(home: HomeScreen(updateService: _NoUpdateService())),
    );
    await tester.pump();

    await tester.tap(find.text('Статистика'));
    await tester.pumpAndSettle();

    expect(find.byType(StatsScreen), findsOneWidget);
  });
}

class _NoUpdateService extends UpdateService {
  @override
  Future<AppUpdate?> checkForUpdate() async => null;
}
