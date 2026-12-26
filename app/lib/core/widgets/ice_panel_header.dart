import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';

/// Shared compact header (`‹` + title + optional trailing widget) for in-sheet panels.
class IcePanelHeader extends StatelessWidget {
  final String title;
  final VoidCallback onBack;
  final Widget? trailing;

  const IcePanelHeader({
    super.key,
    required this.title,
    required this.onBack,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          onPressed: () {
            HapticFeedback.selectionClick();
            onBack();
          },
          tooltip: 'Volver',
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          icon: const Icon(
            LucideIcons.chevronLeft,
            size: 22,
            color: AppColors.iceTextSoft,
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            title,
            style: AppTypography.titleLarge.copyWith(fontSize: 20),
          ),
        ),
        ?trailing,
      ],
    );
  }
}
