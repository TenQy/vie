import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/providers/app_info_providers.dart';
import 'package:vie/core/services/app_update_service.dart';
import 'package:vie/core/services/changelog_parser.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/app_header.dart';
import 'package:vie/core/widgets/app_version_sheet.dart';
import 'package:vie/core/widgets/changelog_section_view.dart';
import 'package:vie/core/widgets/ice_background.dart';
import 'package:vie/core/widgets/ice_bottom_sheet.dart';
import 'package:vie/core/widgets/ice_toast.dart';
import 'package:vie/core/widgets/vie_logo_mark.dart';

/// Full-screen release notes view showing the latest version by default,
/// subtle update check action, version switcher, and category filters.
class ChangelogScreen extends ConsumerStatefulWidget {
  const ChangelogScreen({super.key});

  @override
  ConsumerState<ChangelogScreen> createState() => _ChangelogScreenState();
}

class _ChangelogScreenState extends ConsumerState<ChangelogScreen> {
  static const _allCategories = 'Todo';
  static const _baseFilters = [
    _allCategories,
    'Novedades',
    'Mejoras',
    'Diseño',
    'Correcciones',
  ];

  String _selectedCategory = _allCategories;
  int _selectedReleaseIndex = 0;
  bool _checking = false;

  Future<void> _checkUpdates(String currentVersion) async {
    if (_checking) return;
    setState(() => _checking = true);
    final service = ref.read(appUpdateServiceProvider);
    final result = await service.checkForUpdate(currentVersion: currentVersion);
    if (!mounted) return;
    setState(() => _checking = false);

    switch (result.status) {
      case UpdateCheckStatus.available:
        final release = result.release;
        if (release == null) return;
        await showUpdateAvailableSheet(
          context,
          currentVersion: currentVersion,
          release: release,
          updateService: service,
        );
      case UpdateCheckStatus.upToDate:
        showIceToast(
          context,
          message: 'Ya tienes la última versión',
          icon: LucideIcons.badgeCheck,
          accent: AppColors.iceMint,
        );
      case UpdateCheckStatus.noReleasesYet:
        showIceToast(
          context,
          message: 'Aún no hay versiones publicadas',
          icon: LucideIcons.packageOpen,
          accent: AppColors.iceBlue,
        );
      case UpdateCheckStatus.offline:
        showIceToast(
          context,
          message: 'Sin conexión a internet',
          icon: LucideIcons.wifiOff,
          accent: AppColors.iceCoral,
        );
      case UpdateCheckStatus.rateLimited:
        showIceToast(
          context,
          message: 'Límite temporal de consultas, intenta más tarde',
          icon: LucideIcons.clock,
          accent: AppColors.iceDebtAmber,
        );
      case UpdateCheckStatus.error:
        showIceToast(
          context,
          message: 'No se pudo revisar actualizaciones',
          icon: LucideIcons.triangleAlert,
          accent: AppColors.iceCoral,
        );
    }
  }

  Future<void> _pickVersion(List<ChangelogRelease> releases) async {
    await showIceBottomSheet<void>(
      context,
      builder: (sheetContext) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Versiones anteriores',
            style: AppTypography.titleLarge.copyWith(fontSize: 20),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < releases.length; i++) ...[
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                setState(() {
                  _selectedReleaseIndex = i;
                  _selectedCategory = _allCategories;
                });
                Navigator.of(sheetContext).pop();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: i == _selectedReleaseIndex
                      ? AppColors.iceBlue.withValues(alpha: 0.14)
                      : Colors.white.withValues(alpha: 0.03),
                  border: Border.all(
                    color: i == _selectedReleaseIndex
                        ? AppColors.iceBlue.withValues(alpha: 0.42)
                        : AppColors.frostMist.withValues(alpha: 0.08),
                    width: 0.8,
                  ),
                ),
                child: Row(
                  children: [
                    Text(
                      'Versión ${releases[i].version}',
                      style: AppTypography.bodyLarge.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.iceTextPrimary,
                      ),
                    ),
                    if (i == 0) ...[
                      const SizedBox(width: 8),
                      Text(
                        'Actual',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.iceMint,
                          fontSize: 11,
                        ),
                      ),
                    ],
                    const Spacer(),
                    if (releases[i].date.isNotEmpty)
                      Text(
                        releases[i].date,
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.iceTextMuted,
                          fontSize: 11.5,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (i < releases.length - 1) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final releases =
        ref.watch(changelogReleasesProvider).valueOrNull ?? const [];
    final currentVersion = ref.watch(currentAppVersionProvider);
    final safeIndex = releases.isEmpty
        ? 0
        : _selectedReleaseIndex.clamp(0, releases.length - 1);
    final activeRelease = releases.isEmpty ? null : releases[safeIndex];
    final filters = _buildFilters(activeRelease);
    final sections = _filterSections(activeRelease);
    final topPadding = MediaQuery.paddingOf(context).top + 58;

    return IceBackground(
      child: IceScrollHeaderScaffold(
        title: 'Novedades',
        leading: IconButton(
          tooltip: 'Volver',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            LucideIcons.chevronLeft,
            color: AppColors.iceTextSoft,
          ),
        ),
        actions: [
          if (releases.length > 1)
            IconButton(
              tooltip: 'Otras versiones',
              onPressed: () => _pickVersion(releases),
              icon: const Icon(
                LucideIcons.history,
                size: 19,
                color: AppColors.iceTextSoft,
              ),
            ),
        ],
        body: ListView(
          padding: EdgeInsets.fromLTRB(16, topPadding + 8, 16, 44),
          children: [
            _ReleaseSummaryHeader(
              version: activeRelease?.version ?? currentVersion,
              date: activeRelease?.date ?? '',
              isLatest: safeIndex == 0,
              checking: _checking,
              onCheckUpdates: () => _checkUpdates(currentVersion),
              onPickOtherVersion:
                  releases.length > 1 ? () => _pickVersion(releases) : null,
            ),
            const SizedBox(height: 18),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final filter in filters) ...[
                    _FilterChip(
                      label: filter,
                      selected: _selectedCategory == filter,
                      accent: changelogCategoryAccent(filter),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedCategory = filter);
                      },
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 22),
            if (sections.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 44),
                child: Center(
                  child: Text(
                    'Sin cambios en "$_selectedCategory" para esta versión.',
                    textAlign: TextAlign.center,
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.iceTextMuted,
                    ),
                  ),
                ),
              )
            else
              for (var i = 0; i < sections.length; i++) ...[
                ChangelogSectionView(section: sections[i]),
                if (i < sections.length - 1) const SizedBox(height: 24),
              ],
          ],
        ),
      ),
    );
  }

  List<String> _buildFilters(ChangelogRelease? release) {
    final seen = <String>{..._baseFilters};
    if (release != null) {
      for (final section in release.sections) {
        seen.add(section.title);
      }
    }
    return seen.toList();
  }

  List<ChangelogSection> _filterSections(ChangelogRelease? release) {
    if (release == null) return const [];
    if (_selectedCategory == _allCategories) return release.sections;
    final target = _selectedCategory.toLowerCase();
    return release.sections
        .where((s) => s.title.toLowerCase() == target)
        .toList();
  }
}

class _ReleaseSummaryHeader extends StatelessWidget {
  final String version;
  final String date;
  final bool isLatest;
  final bool checking;
  final VoidCallback onCheckUpdates;
  final VoidCallback? onPickOtherVersion;

  const _ReleaseSummaryHeader({
    required this.version,
    required this.date,
    required this.isLatest,
    required this.checking,
    required this.onCheckUpdates,
    this.onPickOtherVersion,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: VieLogoMark(size: 42),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Versión $version',
                    style: AppTypography.titleLarge.copyWith(fontSize: 19),
                  ),
                  if (!isLatest && onPickOtherVersion != null) ...[
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: onPickOtherVersion,
                      child: Text(
                        'Cambiar',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.iceBlue,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (date.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  isLatest ? 'Actual · $date' : date,
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.iceTextMuted,
                    fontSize: 11.5,
                  ),
                ),
              ],
              const SizedBox(height: 7),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: checking ? null : onCheckUpdates,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (checking)
                        const SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.6,
                            color: AppColors.iceBlue,
                          ),
                        )
                      else
                        const Icon(
                          LucideIcons.refreshCw,
                          size: 12.5,
                          color: AppColors.iceBlue,
                        ),
                      const SizedBox(width: 6),
                      Text(
                        checking
                            ? 'Buscando actualizaciones...'
                            : 'Buscar actualizaciones',
                        style: AppTypography.labelSmall.copyWith(
                          fontSize: 12,
                          color: AppColors.iceBlue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: selected
              ? accent.withValues(alpha: 0.18)
              : Colors.white.withValues(alpha: 0.03),
          border: Border.all(
            color: selected
                ? accent.withValues(alpha: 0.50)
                : AppColors.frostMist.withValues(alpha: 0.08),
            width: 0.8,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.iceTextPrimary : AppColors.iceTextMuted,
          ),
        ),
      ),
    );
  }
}
