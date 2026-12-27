import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

/// Metadata for the latest GitHub Release of Vie.
class AppReleaseInfo {
  final String version;
  final String notes;
  final String htmlUrl;
  final String? apkUrl;

  const AppReleaseInfo({
    required this.version,
    required this.notes,
    required this.htmlUrl,
    this.apkUrl,
  });

  String get downloadUrl => apkUrl ?? htmlUrl;

  factory AppReleaseInfo.fromGitHubJson(Map<String, dynamic> json) {
    final rawTag = (json['tag_name'] as String? ?? '').trim();
    final version = normalizeVersion(rawTag);
    final notes = (json['body'] as String? ?? '').trim();
    final htmlUrl = (json['html_url'] as String? ??
            'https://github.com/TenQy/vie/releases/latest')
        .trim();

    String? apkUrl;
    final assets = json['assets'];
    if (assets is List) {
      for (final asset in assets) {
        if (asset is! Map) continue;
        final name = (asset['name'] as String? ?? '').toLowerCase();
        final url = asset['browser_download_url'] as String?;
        if (name.endsWith('.apk') && url != null && url.isNotEmpty) {
          apkUrl = url;
          break;
        }
      }
    }

    return AppReleaseInfo(
      version: version,
      notes: notes,
      htmlUrl: htmlUrl,
      apkUrl: apkUrl,
    );
  }
}

enum UpdateCheckStatus {
  available,
  upToDate,
  noReleasesYet,
  offline,
  rateLimited,
  error,
}

class UpdateCheckResult {
  final UpdateCheckStatus status;
  final AppReleaseInfo? release;

  const UpdateCheckResult({required this.status, this.release});
}

enum ApkInstallStatus { started, needsPermission, error }

enum ApkDownloadFailure { cancelled, offline, error }

class ApkDownloadProgress {
  final int receivedBytes;
  final int totalBytes;

  const ApkDownloadProgress({
    required this.receivedBytes,
    required this.totalBytes,
  });

  double? get fraction =>
      totalBytes > 0 ? (receivedBytes / totalBytes).clamp(0.0, 1.0) : null;
}

class ApkDownloadResult {
  final String? filePath;
  final ApkDownloadFailure? failure;

  const ApkDownloadResult.success(this.filePath) : failure = null;
  const ApkDownloadResult.failed(this.failure) : filePath = null;
}

class DownloadCancelToken {
  bool isCancelled = false;
  VoidCallback? _onCancel;

  void attachOnCancel(VoidCallback? callback) => _onCancel = callback;

  void cancel() {
    if (isCancelled) return;
    isCancelled = true;
    _onCancel?.call();
    _onCancel = null;
  }
}

String normalizeVersion(String raw) {
  final cleaned = raw.trim();
  return cleaned.startsWith('v') || cleaned.startsWith('V')
      ? cleaned.substring(1)
      : cleaned;
}

/// Returns positive if [a] > [b], negative if [a] < [b], `0` if equal.
/// Follows SemVer precedence including prerelease tags (e.g. `0.2.0 > 0.2.0-beta.1`).
int compareSemver(String a, String b) {
  List<int> coreParts(String v) => v
      .split('.')
      .map((s) => int.tryParse(s) ?? 0)
      .toList();

  (String core, List<String> pre) splitVersion(String raw) {
    final withoutBuild = normalizeVersion(raw).split('+').first;
    final dashIndex = withoutBuild.indexOf('-');
    if (dashIndex == -1) return (withoutBuild, const []);
    final core = withoutBuild.substring(0, dashIndex);
    final preRaw = withoutBuild.substring(dashIndex + 1);
    final pre = preRaw.isEmpty ? const <String>[] : preRaw.split('.');
    return (core, pre);
  }

  final sa = splitVersion(a);
  final sb = splitVersion(b);
  final pa = coreParts(sa.$1);
  final pb = coreParts(sb.$1);
  final len = pa.length > pb.length ? pa.length : pb.length;
  for (var i = 0; i < len; i++) {
    final va = i < pa.length ? pa[i] : 0;
    final vb = i < pb.length ? pb[i] : 0;
    if (va != vb) return va.compareTo(vb);
  }

  // Same core version: stable release ranks higher than any prerelease.
  final preA = sa.$2;
  final preB = sb.$2;
  if (preA.isEmpty && preB.isEmpty) return 0;
  if (preA.isEmpty) return 1;
  if (preB.isEmpty) return -1;

  final preLen = preA.length < preB.length ? preA.length : preB.length;
  for (var i = 0; i < preLen; i++) {
    final idA = preA[i];
    final idB = preB[i];
    if (idA == idB) continue;
    final numA = int.tryParse(idA);
    final numB = int.tryParse(idB);
    if (numA != null && numB != null) return numA.compareTo(numB);
    if (numA != null) return -1;
    if (numB != null) return 1;
    return idA.compareTo(idB);
  }
  return preA.length.compareTo(preB.length);
}

/// Formats bytes into compact human-readable megabytes (e.g. `14.2 MB`).
String formatMegabytes(int bytes) {
  final mb = bytes / (1024 * 1024);
  return '${mb.toStringAsFixed(1)} MB';
}

/// Offline-safe GitHub Releases update checker & streaming APK installer.
class AppUpdateService {
  static const _latestReleaseEndpoint =
      'https://api.github.com/repos/TenQy/vie/releases/latest';
  static const _systemChannel = MethodChannel('com.vie.app/system');

  const AppUpdateService();

  Future<UpdateCheckResult> checkForUpdate({
    required String currentVersion,
  }) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 5);
    try {
      final request = await client
          .getUrl(Uri.parse(_latestReleaseEndpoint))
          .timeout(const Duration(seconds: 5));
      request.headers.set(
        HttpHeaders.acceptHeader,
        'application/vnd.github+json',
      );
      request.headers.set(HttpHeaders.userAgentHeader, 'Vie-App');

      final response =
          await request.close().timeout(const Duration(seconds: 5));
      if (response.statusCode == HttpStatus.notFound) {
        return const UpdateCheckResult(status: UpdateCheckStatus.noReleasesYet);
      }
      if (response.statusCode == HttpStatus.forbidden ||
          response.statusCode == HttpStatus.tooManyRequests) {
        return const UpdateCheckResult(status: UpdateCheckStatus.rateLimited);
      }
      if (response.statusCode != HttpStatus.ok) {
        return const UpdateCheckResult(status: UpdateCheckStatus.error);
      }

      final body = await response
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 5));
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        return const UpdateCheckResult(status: UpdateCheckStatus.error);
      }

      final latest = AppReleaseInfo.fromGitHubJson(decoded);
      if (latest.version.isEmpty) {
        return const UpdateCheckResult(status: UpdateCheckStatus.error);
      }

      final isNewer = compareSemver(latest.version, currentVersion) > 0;
      return UpdateCheckResult(
        status: isNewer
            ? UpdateCheckStatus.available
            : UpdateCheckStatus.upToDate,
        release: latest,
      );
    } on SocketException {
      return const UpdateCheckResult(status: UpdateCheckStatus.offline);
    } on TimeoutException {
      return const UpdateCheckResult(status: UpdateCheckStatus.offline);
    } catch (error) {
      if (kDebugMode) {
        debugPrint('AppUpdateService check skipped: $error');
      }
      return const UpdateCheckResult(status: UpdateCheckStatus.error);
    } finally {
      client.close(force: true);
    }
  }

  /// Streams an APK directly into temporary cache storage with live progress.
  Future<ApkDownloadResult> downloadApk({
    required String url,
    required String version,
    required DownloadCancelToken cancelToken,
    required void Function(ApkDownloadProgress progress) onProgress,
  }) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10);
    cancelToken.attachOnCancel(() => client.close(force: true));
    File? targetFile;
    IOSink? sink;
    try {
      if (cancelToken.isCancelled) {
        return const ApkDownloadResult.failed(ApkDownloadFailure.cancelled);
      }

      final cacheDir = await getTemporaryDirectory();
      final updatesDir = Directory('${cacheDir.path}/updates');
      if (!updatesDir.existsSync()) {
        updatesDir.createSync(recursive: true);
      } else {
        _pruneOldApks(updatesDir);
      }
      targetFile = File('${updatesDir.path}/Vie-v$version.apk');

      final request = await client
          .getUrl(Uri.parse(url))
          .timeout(const Duration(seconds: 12));
      if (cancelToken.isCancelled) {
        return const ApkDownloadResult.failed(ApkDownloadFailure.cancelled);
      }
      request.followRedirects = true;
      request.headers.set(HttpHeaders.userAgentHeader, 'Vie-App');

      final response =
          await request.close().timeout(const Duration(seconds: 15));
      if (cancelToken.isCancelled) {
        return const ApkDownloadResult.failed(ApkDownloadFailure.cancelled);
      }
      if (response.statusCode != HttpStatus.ok) {
        return const ApkDownloadResult.failed(ApkDownloadFailure.error);
      }

      final totalBytes = response.contentLength;
      var receivedBytes = 0;
      final activeSink = targetFile.openWrite();
      sink = activeSink;

      await for (final chunk in response) {
        if (cancelToken.isCancelled) {
          await activeSink.close();
          sink = null;
          _safeDelete(targetFile);
          return const ApkDownloadResult.failed(ApkDownloadFailure.cancelled);
        }
        activeSink.add(chunk);
        receivedBytes += chunk.length;
        onProgress(
          ApkDownloadProgress(
            receivedBytes: receivedBytes,
            totalBytes: totalBytes,
          ),
        );
      }

      await activeSink.flush();
      await activeSink.close();
      sink = null;
      return ApkDownloadResult.success(targetFile.path);
    } on SocketException {
      await _cleanup(sink, targetFile);
      return ApkDownloadResult.failed(
        cancelToken.isCancelled
            ? ApkDownloadFailure.cancelled
            : ApkDownloadFailure.offline,
      );
    } on HttpException {
      await _cleanup(sink, targetFile);
      return ApkDownloadResult.failed(
        cancelToken.isCancelled
            ? ApkDownloadFailure.cancelled
            : ApkDownloadFailure.error,
      );
    } on TimeoutException {
      await _cleanup(sink, targetFile);
      return ApkDownloadResult.failed(
        cancelToken.isCancelled
            ? ApkDownloadFailure.cancelled
            : ApkDownloadFailure.offline,
      );
    } catch (error) {
      if (kDebugMode && !cancelToken.isCancelled) {
        debugPrint('AppUpdateService downloadApk failed: $error');
      }
      await _cleanup(sink, targetFile);
      return ApkDownloadResult.failed(
        cancelToken.isCancelled
            ? ApkDownloadFailure.cancelled
            : ApkDownloadFailure.error,
      );
    } finally {
      cancelToken.attachOnCancel(null);
      client.close(force: true);
    }
  }

  /// Reads the version dismissed via "Omitir esta versión", if any.
  Future<String?> getSkippedVersion() async {
    try {
      final file = await _prefsFile();
      if (!file.existsSync()) return null;
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is Map<String, dynamic>) {
        final raw = decoded['skippedVersion'];
        if (raw is String && raw.trim().isNotEmpty) return raw.trim();
      }
    } catch (error) {
      if (kDebugMode) {
        debugPrint('AppUpdateService getSkippedVersion failed: $error');
      }
    }
    return null;
  }

  /// Persists (or clears when `null`) the skipped update version locally.
  Future<void> setSkippedVersion(String? version) async {
    try {
      final file = await _prefsFile();
      final payload = version == null || version.trim().isEmpty
          ? <String, dynamic>{}
          : <String, dynamic>{'skippedVersion': normalizeVersion(version)};
      await file.writeAsString(jsonEncode(payload), flush: true);
    } catch (error) {
      if (kDebugMode) {
        debugPrint('AppUpdateService setSkippedVersion failed: $error');
      }
    }
  }

  Future<ApkInstallStatus> installApk(String filePath) async {
    try {
      final status = await _systemChannel.invokeMethod<String>(
        'installApk',
        <String, String>{'path': filePath},
      );
      return switch (status) {
        'started' => ApkInstallStatus.started,
        'needsPermission' => ApkInstallStatus.needsPermission,
        _ => ApkInstallStatus.error,
      };
    } catch (error) {
      if (kDebugMode) {
        debugPrint('AppUpdateService installApk failed: $error');
      }
      return ApkInstallStatus.error;
    }
  }

  /// Fallback to open a release page in the system browser.
  Future<bool> openUrl(String url) async {
    try {
      final ok = await _systemChannel.invokeMethod<bool>(
        'openUrl',
        <String, String>{'url': url},
      );
      return ok ?? false;
    } catch (error) {
      if (kDebugMode) {
        debugPrint('AppUpdateService openUrl failed: $error');
      }
      return false;
    }
  }

  Future<File> _prefsFile() async {
    final dir = await getApplicationSupportDirectory();
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return File('${dir.path}/update_prefs.json');
  }

  void _pruneOldApks(Directory updatesDir) {
    try {
      for (final entity in updatesDir.listSync()) {
        if (entity is File && entity.path.toLowerCase().endsWith('.apk')) {
          _safeDelete(entity);
        }
      }
    } catch (_) {}
  }

  Future<void> _cleanup(IOSink? sink, File? file) async {
    try {
      await sink?.close();
    } catch (_) {}
    _safeDelete(file);
  }

  void _safeDelete(File? file) {
    try {
      if (file != null && file.existsSync()) file.deleteSync();
    } catch (_) {}
  }
}
