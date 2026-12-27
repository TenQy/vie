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

  void cancel() => isCancelled = true;
}

String normalizeVersion(String raw) {
  final cleaned = raw.trim();
  return cleaned.startsWith('v') || cleaned.startsWith('V')
      ? cleaned.substring(1)
      : cleaned;
}

/// Returns positive if [a] > [b], negative if [a] < [b], `0` if equal.
int compareSemver(String a, String b) {
  List<int> parts(String v) => normalizeVersion(v)
      .split('+')
      .first
      .split('-')
      .first
      .split('.')
      .map((s) => int.tryParse(s) ?? 0)
      .toList();

  final pa = parts(a);
  final pb = parts(b);
  final len = pa.length > pb.length ? pa.length : pb.length;
  for (var i = 0; i < len; i++) {
    final va = i < pa.length ? pa[i] : 0;
    final vb = i < pb.length ? pb[i] : 0;
    if (va != vb) return va.compareTo(vb);
  }
  return 0;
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
    File? targetFile;
    IOSink? sink;
    try {
      final cacheDir = await getTemporaryDirectory();
      final updatesDir = Directory('${cacheDir.path}/updates');
      if (!updatesDir.existsSync()) {
        updatesDir.createSync(recursive: true);
      }
      targetFile = File('${updatesDir.path}/Vie-v$version.apk');
      if (targetFile.existsSync()) {
        targetFile.deleteSync();
      }

      final request = await client
          .getUrl(Uri.parse(url))
          .timeout(const Duration(seconds: 12));
      request.followRedirects = true;
      request.headers.set(HttpHeaders.userAgentHeader, 'Vie-App');

      final response =
          await request.close().timeout(const Duration(seconds: 15));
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
      return const ApkDownloadResult.failed(ApkDownloadFailure.offline);
    } on TimeoutException {
      await _cleanup(sink, targetFile);
      return const ApkDownloadResult.failed(ApkDownloadFailure.offline);
    } catch (error) {
      if (kDebugMode) {
        debugPrint('AppUpdateService downloadApk failed: $error');
      }
      await _cleanup(sink, targetFile);
      return const ApkDownloadResult.failed(ApkDownloadFailure.error);
    } finally {
      client.close(force: true);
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
