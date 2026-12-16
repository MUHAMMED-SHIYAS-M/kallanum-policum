import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import '../constants/app_constants.dart';

/// Metadata for a newer APK release published on GitHub Releases.
class AppUpdateInfo {
  final String versionLabel;
  final String apkDownloadUrl;
  final String releaseNotes;

  const AppUpdateInfo({
    required this.versionLabel,
    required this.apkDownloadUrl,
    required this.releaseNotes,
  });
}

/// Offline-safe GitHub Releases updater.
/// Silently returns null when offline or unconfigured so local Wi-Fi play is never blocked.
class AppUpdater {
  AppUpdater._();
  static final AppUpdater instance = AppUpdater._();

  static const MethodChannel _channel =
      MethodChannel('com.kallanumpolicum/hotspot');

  bool get isConfigured =>
      AppConstants.githubOwner.isNotEmpty &&
      AppConstants.githubOwner != 'YOUR_GITHUB_USERNAME' &&
      AppConstants.githubRepo.isNotEmpty;

  Future<AppUpdateInfo?> checkForUpdate() async {
    if (!isConfigured) return null;

    HttpClient? client;
    try {
      final versionInfo =
          await _channel.invokeMethod<Map<Object?, Object?>>('getAppVersionInfo');
      if (versionInfo == null) return null;
      final currentName = versionInfo['versionName'] as String? ?? '1.0.0';
      final currentCode = (versionInfo['versionCode'] as num?)?.toInt() ?? 1;

      client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
      final uri = Uri.https(
        'api.github.com',
        '/repos/${AppConstants.githubOwner}/${AppConstants.githubRepo}/releases/latest',
      );
      final req = await client.getUrl(uri).timeout(const Duration(seconds: 4));
      req.headers.set(HttpHeaders.userAgentHeader, 'KallanumPolicumUpdater');
      req.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');

      final res = await req.close().timeout(const Duration(seconds: 4));
      if (res.statusCode != 200) return null;

      final body = await utf8.decoder.bind(res).join();
      final json = jsonDecode(body) as Map<String, dynamic>;
      final tagName = (json['tag_name'] as String? ?? '').trim();
      if (tagName.isEmpty) return null;

      if (!_isRemoteNewer(tagName, currentName, currentCode)) {
        return null;
      }

      final assets = json['assets'] as List<dynamic>? ?? const [];
      String? apkUrl;
      for (final item in assets) {
        final map = item as Map<String, dynamic>;
        final name = (map['name'] as String? ?? '').toLowerCase();
        if (name.endsWith('.apk')) {
          apkUrl = map['browser_download_url'] as String?;
          break;
        }
      }
      if (apkUrl == null || apkUrl.isEmpty) return null;

      return AppUpdateInfo(
        versionLabel: tagName,
        apkDownloadUrl: apkUrl,
        releaseNotes: json['body'] as String? ?? '',
      );
    } catch (_) {
      return null;
    } finally {
      client?.close(force: true);
    }
  }

  /// Downloads the APK to app cache and launches Android's package installer.
  /// Returns `'LAUNCHED'`, `'PERMISSION_NEEDED'`, or `'ERROR'`.
  Future<String> downloadAndInstall(
    AppUpdateInfo update, {
    void Function(double progress)? onProgress,
  }) async {
    HttpClient? client;
    try {
      final versionInfo =
          await _channel.invokeMethod<Map<Object?, Object?>>('getAppVersionInfo');
      final cacheDir = versionInfo?['cacheDir'] as String?;
      if (cacheDir == null || cacheDir.isEmpty) return 'ERROR';

      final filePath = '$cacheDir${Platform.pathSeparator}kp_update.apk';
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
      }

      client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
      final req = await client.getUrl(Uri.parse(update.apkDownloadUrl));
      req.headers.set(HttpHeaders.userAgentHeader, 'KallanumPolicumUpdater');
      final res = await req.close();
      if (res.statusCode != 200) return 'ERROR';

      final total = res.contentLength;
      int received = 0;
      final sink = file.openWrite();
      await for (final chunk in res) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) {
          onProgress?.call((received / total).clamp(0.0, 1.0));
        }
      }
      await sink.flush();
      await sink.close();

      final result = await _channel.invokeMethod<String>(
        'installApk',
        {'filePath': filePath},
      );
      return result ?? 'ERROR';
    } catch (_) {
      return 'ERROR';
    } finally {
      client?.close(force: true);
    }
  }

  static bool isRemoteNewerForTest(
    String remoteTag,
    String currentName,
    int currentCode,
  ) =>
      _isRemoteNewer(remoteTag, currentName, currentCode);

  static bool _isRemoteNewer(
    String remoteTag,
    String currentName,
    int currentCode,
  ) {
    final cleaned = remoteTag.replaceFirst(RegExp(r'^[vV]'), '');
    final parts = cleaned.split('+');
    final remoteSemver = _parseSemver(parts[0]);
    final localSemver = _parseSemver(currentName.split('+')[0]);

    for (int i = 0; i < 3; i++) {
      if (remoteSemver[i] > localSemver[i]) return true;
      if (remoteSemver[i] < localSemver[i]) return false;
    }

    if (parts.length > 1) {
      final remoteCode = int.tryParse(parts[1]) ?? 0;
      if (remoteCode > currentCode) return true;
    }
    return false;
  }

  static List<int> _parseSemver(String raw) {
    final nums = raw.split('.');
    return List.generate(
      3,
      (i) => i < nums.length ? (int.tryParse(nums[i].replaceAll(RegExp(r'[^0-9]'), '')) ?? 0) : 0,
    );
  }
}
