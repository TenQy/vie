import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vie/core/services/app_update_service.dart';
import 'package:vie/core/services/changelog_parser.dart';

/// Loads and parses the bundled `assets/changelog.md` once per app session.
final changelogReleasesProvider =
    FutureProvider<List<ChangelogRelease>>((ref) async {
  final raw = await rootBundle.loadString('assets/changelog.md');
  return ChangelogParser.parse(raw);
});

/// Single source of truth for the displayed app version from `CHANGELOG.md`.
final currentAppVersionProvider = Provider<String>((ref) {
  final releases = ref.watch(changelogReleasesProvider).valueOrNull;
  if (releases == null || releases.isEmpty) return '0.1.0';
  return releases.first.version;
});

final appUpdateServiceProvider = Provider<AppUpdateService>(
  (_) => const AppUpdateService(),
);
