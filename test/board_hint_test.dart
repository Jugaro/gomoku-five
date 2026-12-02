import 'package:flutter_test/flutter_test.dart';
import 'package:gomoku5/app_services.dart';
import 'package:gomoku5/settings/settings_controller.dart';
import 'package:gomoku5/ui/game_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    audioService.applySettings(
      const AppSettings(soundEnabled: false, musicEnabled: false),
    );
  });

  const hintText = 'Коснитесь клетки';

  testWidgets('подсказка видна при включённой настройке', (tester) async {
    final controller = await _pumpGame(tester);

    expect(controller.value.boardHintsEnabled, isTrue);
    expect(find.textContaining(hintText), findsOneWidget);
  });

  testWidgets('подсказка не показывается при выключенной настройке', (
    tester,
  ) async {
    final controller = SettingsController();
    addTearDown(controller.dispose);
    await controller.setBoardHintsEnabled(false);

    await _pumpGame(tester, controller: controller);

    expect(find.textContaining(hintText), findsNothing);
  });

  testWidgets('крестик выключает подсказку в настройках навсегда', (
    tester,
  ) async {
    final controller = await _pumpGame(tester);

    await tester.tap(find.byTooltip('Скрыть подсказку'));
    await tester.pump();

    expect(find.textContaining(hintText), findsNothing);
    expect(controller.value.boardHintsEnabled, isFalse);

    final restored = SettingsController();
    addTearDown(restored.dispose);
    await restored.load();
    expect(restored.value.boardHintsEnabled, isFalse);
  });

  testWidgets('повторное включение возвращает подсказку при входе в игру', (
    tester,
  ) async {
    final controller = SettingsController();
    addTearDown(controller.dispose);
    await controller.setBoardHintsEnabled(false);
    await _pumpGame(tester, controller: controller);
    expect(find.textContaining(hintText), findsNothing);

    await controller.setBoardHintsEnabled(true);
    await _pumpGame(tester, controller: controller);

    expect(find.textContaining(hintText), findsOneWidget);
  });
}

Future<SettingsController> _pumpGame(
  WidgetTester tester, {
  SettingsController? controller,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(1000, 900);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);

  final settings = controller ?? SettingsController();
  if (controller == null) addTearDown(settings.dispose);
  await tester.pumpWidget(
    SettingsScope(
      controller: settings,
      child: const MaterialApp(home: GameScreen(mode: GameMode.twoPlayers)),
    ),
  );
  await tester.pump();
  return settings;
}
