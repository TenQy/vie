import 'package:flutter_test/flutter_test.dart';
import 'package:vie/core/services/app_update_service.dart';
import 'package:vie/core/services/changelog_parser.dart';

void main() {
  group('ChangelogParser', () {
    test('parses versions, dates, categories, and bullet entries', () {
      const sample = '''
# Changelog

## [0.2.0] - 2027-01-10

### Novedades
- Sincronización en la nube.

### Correcciones
- Corrige fecha de corte.

## [0.1.0] - 2026-12-27

### Diseño
- Nuevo logo y splash animado.
''';
      final releases = ChangelogParser.parse(sample);
      expect(releases, hasLength(2));
      expect(releases.first.version, '0.2.0');
      expect(releases.first.date, '2027-01-10');
      expect(releases.first.sections, hasLength(2));
      expect(releases.first.sections.first.title, 'Novedades');
      expect(releases.first.sections.first.items, ['Sincronización en la nube.']);
      expect(releases.last.version, '0.1.0');
      expect(releases.last.sections.single.title, 'Diseño');
    });

    test('returns empty list for blank or header-only markdown', () {
      expect(ChangelogParser.parse('# Changelog\n\nNada aún.'), isEmpty);
    });

    test('parses release body sections without a version header', () {
      const body = '''
### Novedades
- Guarda tus finanzas en la nube.
  Y sincroniza al instante.

### Correcciones
* Corrige aviso duplicado.
''';
      final sections = ChangelogParser.parseSections(body);
      expect(sections, hasLength(2));
      expect(
        sections.first.items.single,
        'Guarda tus finanzas en la nube. Y sincroniza al instante.',
      );
      expect(sections.last.items.single, 'Corrige aviso duplicado.');
    });
  });

  group('compareSemver', () {
    test('compares major, minor, patch, and optional v prefix', () {
      expect(compareSemver('v0.2.0', '0.1.0'), greaterThan(0));
      expect(compareSemver('0.1.10', '0.1.2'), greaterThan(0));
      expect(compareSemver('v0.1.0', '0.1.0'), 0);
      expect(compareSemver('0.1.0', '1.0.0'), lessThan(0));
    });

    test('ranks stable releases above prereleases with the same core', () {
      expect(compareSemver('0.2.0', '0.2.0-beta.1'), greaterThan(0));
      expect(compareSemver('0.2.0-beta.2', '0.2.0-beta.1'), greaterThan(0));
      expect(compareSemver('0.2.0-alpha', '0.2.0-beta'), lessThan(0));
      expect(compareSemver('0.2.0-beta.1', '0.2.0-beta.1'), 0);
    });
  });

  group('DownloadCancelToken', () {
    test('invokes onCancel callback once when cancelled', () {
      final token = DownloadCancelToken();
      var calls = 0;
      token.attachOnCancel(() => calls++);
      token.cancel();
      token.cancel();
      expect(token.isCancelled, isTrue);
      expect(calls, 1);
    });
  });

  group('AppReleaseInfo.fromGitHubJson', () {
    test('extracts normalized version and APK asset URL', () {
      final info = AppReleaseInfo.fromGitHubJson({
        'tag_name': 'v0.2.0',
        'body': '### Novedades\n- Nuevo resumen.',
        'html_url': 'https://github.com/TenQy/vie/releases/tag/v0.2.0',
        'assets': [
          {
            'name': 'notes.txt',
            'browser_download_url': 'https://example.com/notes.txt',
          },
          {
            'name': 'Vie-v0.2.0.apk',
            'browser_download_url': 'https://example.com/Vie-v0.2.0.apk',
          },
        ],
      });

      expect(info.version, '0.2.0');
      expect(info.apkUrl, 'https://example.com/Vie-v0.2.0.apk');
      expect(info.downloadUrl, 'https://example.com/Vie-v0.2.0.apk');
    });

    test('falls back to html_url when no APK asset is attached', () {
      final info = AppReleaseInfo.fromGitHubJson({
        'tag_name': 'v0.1.0',
        'html_url': 'https://github.com/TenQy/vie/releases/tag/v0.1.0',
        'assets': const [],
      });

      expect(info.apkUrl, isNull);
      expect(
        info.downloadUrl,
        'https://github.com/TenQy/vie/releases/tag/v0.1.0',
      );
    });
  });
}
