import 'package:flutter_test/flutter_test.dart';
import 'package:gomoku5/services/update_service.dart';
import 'package:gomoku5/ui/home_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('при наличии обновления главная показывает карточку установки', (
    tester,
  ) async {
    final service = _FakeUpdateService();
    await tester.pumpWidget(
      MaterialApp(home: HomeScreen(updateService: service)),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Доступно обновление'), findsOneWidget);
    expect(find.textContaining('Версия 9.9.9'), findsOneWidget);

    await tester.ensureVisible(find.text('Скачать и установить'));
    await tester.pump();
    await tester.tap(find.text('Скачать и установить'));
    await tester.pump();

    expect(service.downloaded, isTrue);
    expect(service.openedInstaller, isTrue);
  });
}

class _FakeUpdateService extends UpdateService {
  static const update = AppUpdate(
    version: '9.9.9',
    apkUrl: 'https://example.com/gomoku5.apk',
    releaseUrl: 'https://example.com/release',
    name: 'v9.9.9',
  );

  bool downloaded = false;
  bool openedInstaller = false;

  @override
  Future<AppUpdate?> checkForUpdate() async => update;

  @override
  Future<String> downloadApk(
    AppUpdate update, {
    void Function(double progress)? onProgress,
  }) async {
    downloaded = true;
    onProgress?.call(1);
    return '/tmp/gomoku5.apk';
  }

  @override
  Future<void> openInstaller(String apkPath) async {
    openedInstaller = true;
  }
}
