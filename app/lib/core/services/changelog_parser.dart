/// A categorized group of short changelog entries (e.g. Feature, Fixes).
class ChangelogSection {
  final String title;
  final List<String> items;

  const ChangelogSection({required this.title, required this.items});
}

/// A single version entry parsed from Keep a Changelog markdown.
class ChangelogRelease {
  final String version;
  final String date;
  final List<ChangelogSection> sections;

  const ChangelogRelease({
    required this.version,
    required this.date,
    required this.sections,
  });
}

/// Minimal pure-Dart parser for the repository's `CHANGELOG.md`.
abstract final class ChangelogParser {
  static final _releaseHeader = RegExp(
    r'^##\s+\[([^\]]+)\](?:\s*-\s*(.+))?$',
  );
  static final _sectionHeader = RegExp(r'^###\s+(.+)$');
  static final _bulletLine = RegExp(r'^[-*]\s+(.+)$');

  static List<ChangelogRelease> parse(String markdown) {
    final releases = <ChangelogRelease>[];
    String? currentVersion;
    var currentDate = '';
    var bodyLines = <String>[];

    void flushRelease() {
      if (currentVersion != null) {
        releases.add(
          ChangelogRelease(
            version: currentVersion!,
            date: currentDate,
            sections: _collectSections(bodyLines),
          ),
        );
      }
      currentVersion = null;
      currentDate = '';
      bodyLines = <String>[];
    }

    for (final rawLine in markdown.split('\n')) {
      final releaseMatch = _releaseHeader.firstMatch(rawLine.trim());
      if (releaseMatch != null) {
        flushRelease();
        currentVersion = releaseMatch.group(1)!.trim();
        currentDate = (releaseMatch.group(2) ?? '').trim();
        continue;
      }
      if (currentVersion != null) bodyLines.add(rawLine);
    }

    flushRelease();
    return List.unmodifiable(releases);
  }

  /// Parses release notes body (without a `## [version]` header), such as
  /// the markdown returned by GitHub Releases.
  static List<ChangelogSection> parseSections(String markdown) {
    return _collectSections(markdown.split('\n'));
  }

  static List<ChangelogSection> _collectSections(List<String> lines) {
    final sections = <ChangelogSection>[];
    String? currentTitle;
    var currentItems = <String>[];

    void flush() {
      if (currentTitle != null && currentItems.isNotEmpty) {
        sections.add(
          ChangelogSection(
            title: currentTitle!,
            items: List.unmodifiable(currentItems),
          ),
        );
      }
      currentTitle = null;
      currentItems = <String>[];
    }

    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      final sectionMatch = _sectionHeader.firstMatch(line);
      if (sectionMatch != null) {
        flush();
        currentTitle = sectionMatch.group(1)!.trim();
        continue;
      }
      if (currentTitle == null) continue;

      final bulletMatch = _bulletLine.firstMatch(line);
      if (bulletMatch != null) {
        currentItems.add(bulletMatch.group(1)!.trim());
      } else if (currentItems.isNotEmpty &&
          (rawLine.startsWith('  ') || rawLine.startsWith('\t'))) {
        // Append wrapped continuation line to the previous bullet entry.
        currentItems[currentItems.length - 1] =
            '${currentItems.last} $line';
      }
    }

    flush();
    return List.unmodifiable(sections);
  }
}
