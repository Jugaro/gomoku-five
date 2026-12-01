import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

class AppUpdate {
  const AppUpdate({
    required this.version,
    required this.apkUrl,
    required this.releaseUrl,
    required this.name,
    this.size,
  });

  final String version;
  final String apkUrl;
  final String releaseUrl;
  final String name;
  final int? size;
}

class UpdateService {
  UpdateService({http.Client? client}) : _client = client ?? http.Client();

  static const _latestReleaseUrl =
      'https://api.github.com/repos/Jugaro/gomoku-five/releases/latest';

  final http.Client _client;

  Future<AppUpdate?> checkForUpdate() async {
    if (kIsWeb || !Platform.isAndroid) return null;
    final packageInfo = await PackageInfo.fromPlatform();
    final response = await _client.get(
      Uri.parse(_latestReleaseUrl),
      headers: const {'Accept': 'application/vnd.github+json'},
    );
    if (response.statusCode == 404) return null;
    if (response.statusCode != 200) {
      throw StateError('GitHub вернул ${response.statusCode}');
    }
    final update = releaseFromJson(
      jsonDecode(response.body) as Map<String, Object?>,
    );
    if (update == null) return null;
    return isNewerVersion(update.version, packageInfo.version) ? update : null;
  }

  Future<String> downloadApk(
    AppUpdate update, {
    void Function(double progress)? onProgress,
  }) async {
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/gomoku5-${update.version}.apk');
    if (await file.exists()) await file.delete();

    final request = http.Request('GET', Uri.parse(update.apkUrl));
    final response = await _client.send(request);
    if (response.statusCode != 200) {
      throw StateError('Не удалось скачать APK: ${response.statusCode}');
    }
    final total = response.contentLength ?? 0;
    var received = 0;
    final sink = file.openWrite();
    await response.stream.forEach((chunk) {
      received += chunk.length;
      sink.add(chunk);
      if (total > 0) onProgress?.call(received / total);
    });
    await sink.close();
    final actualSize = await file.length();
    try {
      ensureCompleteDownload(actualSize, update.size ?? (total > 0 ? total : null));
    } catch (_) {
      await file.delete();
      rethrow;
    }
    return file.path;
  }

  static void ensureCompleteDownload(int actualSize, int? expectedSize) {
    if (expectedSize != null && actualSize != expectedSize) {
      throw StateError(
        'APK скачан не полностью: $actualSize из $expectedSize байт',
      );
    }
  }

  Future<void> openInstaller(String apkPath) async {
    await OpenFilex.open(
      apkPath,
      type: 'application/vnd.android.package-archive',
    );
  }

  static AppUpdate? releaseFromJson(Map<String, Object?> json) {
    final tag = json['tag_name'];
    final htmlUrl = json['html_url'];
    final assets = json['assets'];
    if (tag is! String || htmlUrl is! String || assets is! List) return null;
    for (final asset in assets) {
      if (asset is! Map<String, Object?>) continue;
      final name = asset['name'];
      final url = asset['browser_download_url'];
      if (name is String &&
          url is String &&
          name.toLowerCase().endsWith('.apk')) {
        final size = asset['size'];
        return AppUpdate(
          version: normalizeVersion(tag),
          apkUrl: url,
          releaseUrl: htmlUrl,
          name: tag,
          size: size is int ? size : null,
        );
      }
    }
    return null;
  }

  static String normalizeVersion(String tag) {
    final value = tag.trim();
    return value.startsWith('v') ? value.substring(1) : value;
  }

  static bool isNewerVersion(String candidate, String current) {
    final candidateParts = _versionParts(candidate);
    final currentParts = _versionParts(current);
    for (var i = 0; i < 3; i++) {
      if (candidateParts[i] > currentParts[i]) return true;
      if (candidateParts[i] < currentParts[i]) return false;
    }
    return false;
  }

  static List<int> _versionParts(String version) {
    final normalized = normalizeVersion(version);
    final parts = normalized.split('.');
    return List<int>.generate(3, (index) {
      if (index >= parts.length) return 0;
      return int.tryParse(parts[index].split('+').first) ?? 0;
    });
  }
}
