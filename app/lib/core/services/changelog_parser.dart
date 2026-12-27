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
  static final _bulletLine = RegExp(r'^-\s+(.+)$');

  static List<ChangelogRelease> parse(String markdown) {
    final releases = <ChangelogRelease>[];
    String? currentVersion;
    var currentDate = '';
    var currentSections = <ChangelogSection>[];
    String? currentSectionTitle;
    var currentItems = <String>[];

    void flushSection() {
      if (currentSectionTitle != null && currentItems.isNotEmpty) {
        currentSections.add(
          ChangelogSection(
            title: currentSectionTitle!,
            items: List.unmodifiable(currentItems),
          ),
        );
      }
      currentSectionTitle = null;
      currentItems = <String>[];
    }

    void flushRelease() {
      flushSection();
      if (currentVersion != null) {
        releases.add(
          ChangelogRelease(
            version: currentVersion!,
            date: currentDate,
            sections: List.unmodifiable(currentSections),
          ),
        );
      }
      currentVersion = null;
      currentDate = '';
      currentSections = <ChangelogSection>[];
    }

    for (final rawLine in markdown.split('\n')) {
      final line = rawLine.trim();
      final releaseMatch = _releaseHeader.firstMatch(line);
      if (releaseMatch != null) {
        flushRelease();
        currentVersion = releaseMatch.group(1)!.trim();
        currentDate = (releaseMatch.group(2) ?? '').trim();
        continue;
      }
      if (currentVersion == null) continue;

      final sectionMatch = _sectionHeader.firstMatch(line);
      if (sectionMatch != null) {
        flushSection();
        currentSectionTitle = sectionMatch.group(1)!.trim();
        continue;
      }
      final bulletMatch = _bulletLine.firstMatch(line);
      if (bulletMatch != null && currentSectionTitle != null) {
        currentItems.add(bulletMatch.group(1)!.trim());
      }
    }

    flushRelease();
    return List.unmodifiable(releases);
  }

  /// Parses release notes body (without a `## [version]` header), such as
  /// the markdown returned by GitHub Releases.
  static List<ChangelogSection> parseSections(String markdown) {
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

    for (final rawLine in markdown.split('\n')) {
      final line = rawLine.trim();
      final sectionMatch = _sectionHeader.firstMatch(line);
      if (sectionMatch != null) {
        flush();
        currentTitle = sectionMatch.group(1)!.trim();
        continue;
      }
      final bulletMatch = _bulletLine.firstMatch(line);
      if (bulletMatch != null && currentTitle != null) {
        currentItems.add(bulletMatch.group(1)!.trim());
      }
    }

    flush();
    return List.unmodifiable(sections);
  }
}
