import 'package:flutter_test/flutter_test.dart';
import 'package:gomoku5/services/update_service.dart';

void main() {
  test('новая версия определяется по semver тегу', () {
    expect(UpdateService.isNewerVersion('0.4.6', '0.4.5'), isTrue);
    expect(UpdateService.isNewerVersion('v0.5.0', '0.4.9'), isTrue);
    expect(UpdateService.isNewerVersion('1.0.0', '0.9.9'), isTrue);
    expect(UpdateService.isNewerVersion('0.4.5', '0.4.5'), isFalse);
    expect(UpdateService.isNewerVersion('0.4.4', '0.4.5'), isFalse);
    expect(UpdateService.isNewerVersion('0.4.5+6', '0.4.5'), isFalse);
  });

  test('из GitHub Release выбирается APK asset', () {
    final update = UpdateService.releaseFromJson({
      'tag_name': 'v0.4.6',
      'html_url': 'https://github.com/Jugaro/gomoku-five/releases/tag/v0.4.6',
      'assets': [
        {
          'name': 'sources.zip',
          'browser_download_url': 'https://example.com/sources.zip',
        },
        {
          'name': 'gomoku5.apk',
          'browser_download_url': 'https://example.com/gomoku5.apk',
          'size': 57482378,
        },
      ],
    });

    expect(update, isNotNull);
    expect(update!.version, '0.4.6');
    expect(update.apkUrl, 'https://example.com/gomoku5.apk');
    expect(update.size, 57482378);
    expect(update.releaseUrl, contains('/releases/tag/v0.4.6'));
  });

  test('размер скачанного APK обязан совпадать с GitHub asset', () {
    expect(
      () => UpdateService.ensureCompleteDownload(100, 100),
      returnsNormally,
    );
    expect(
      () => UpdateService.ensureCompleteDownload(99, 100),
      throwsStateError,
    );
    expect(
      () => UpdateService.ensureCompleteDownload(99, null),
      returnsNormally,
    );
  });

  test('релиз без APK не считается обновлением', () {
    expect(
      UpdateService.releaseFromJson({
        'tag_name': 'v0.4.6',
        'html_url': 'https://example.com/release',
        'assets': <Object?>[],
      }),
      isNull,
    );
  });
}
