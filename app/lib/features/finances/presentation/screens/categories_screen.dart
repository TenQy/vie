import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/app_header.dart';
import 'package:vie/core/widgets/ice_background.dart';
import 'package:vie/core/widgets/ice_grouped_list.dart';
import 'package:vie/features/finances/domain/entities/category_entity.dart';
import 'package:vie/features/finances/presentation/controllers/finances_providers.dart';
import 'package:vie/features/finances/presentation/utils/finances_visuals.dart';
import 'package:vie/features/finances/presentation/widgets/settings/category_form_sheet.dart';

/// Lists and manages expense & income categories with pastel colors and icons.
class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  CategoryType _tab = CategoryType.expense;

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(financeCategoriesProvider).valueOrNull ?? const [];
    final items = all.where((c) => c.type == _tab).toList();
    final nextOrder = items.isEmpty
        ? 0
        : (items.map((c) => c.orderIndex).reduce((a, b) => a > b ? a : b) + 1);
    final topPadding = MediaQuery.paddingOf(context).top + 58;

    return IceBackground(
      child: IceScrollHeaderScaffold(
        title: 'Categorías',
        leading: IconButton(
          tooltip: 'Volver',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            LucideIcons.chevronLeft,
            color: AppColors.iceTextSoft,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Nueva categoría',
            onPressed: () => showCategoryFormSheet(
              context,
              initialType: _tab,
              nextOrderIndex: nextOrder,
            ),
            icon: const Icon(
              LucideIcons.plus,
              size: 21,
              color: AppColors.iceTextSoft,
            ),
          ),
        ],
        body: ListView(
          padding: EdgeInsets.fromLTRB(16, topPadding + 10, 16, 40),
          children: [
            _CategoryTabBar(
              selected: _tab,
              onChanged: (next) => setState(() => _tab = next),
            ),
            const SizedBox(height: 16),
            IceGroupedList(
              children: [
                for (final category in items)
                  _CategoryRow(
                    category: category,
                    onTap: () => showCategoryFormSheet(
                      context,
                      initialType: _tab,
                      existing: category,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'Las categorías base no se eliminan, pero puedes personalizarlas.',
              textAlign: TextAlign.center,
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.iceTextMuted.withValues(alpha: 0.8),
                fontSize: 10.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryTabBar extends StatelessWidget {
  final CategoryType selected;
  final ValueChanged<CategoryType> onChanged;

  const _CategoryTabBar({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: Colors.white.withValues(alpha: 0.04),
        border: Border.all(
          color: AppColors.frostMist.withValues(alpha: 0.08),
          width: 0.7,
        ),
      ),
      child: Row(
        children: [
          for (final type in CategoryType.values)
            Expanded(
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onChanged(type);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: selected == type
                        ? AppColors.iceBlue.withValues(alpha: 0.18)
                        : Colors.transparent,
                  ),
                  child: Text(
                    type == CategoryType.expense ? 'Gastos' : 'Ingresos',
                    textAlign: TextAlign.center,
                    style: AppTypography.labelSmall.copyWith(
                      fontSize: 12.5,
                      color: selected == type
                          ? AppColors.iceTextPrimary
                          : AppColors.iceTextMuted,
                      fontWeight:
                          selected == type ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  final CategoryEntity category;
  final VoidCallback onTap;

  const _CategoryRow({required this.category, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = FinancesVisuals.parseColor(category.colorHex);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: 0.16),
              ),
              child: Icon(
                FinancesVisuals.iconForKey(category.iconKey),
                size: 16,
                color: color,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                category.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyLarge.copyWith(
                  fontSize: 14.5,
                  color: AppColors.iceTextPrimary,
                ),
              ),
            ),
            if (category.isSystem) ...[
              Text(
                'Base',
                style: AppTypography.labelSmall.copyWith(
                  fontSize: 10.5,
                  color: AppColors.iceTextMuted.withValues(alpha: 0.72),
                ),
              ),
              const SizedBox(width: 6),
            ],
            const Icon(
              LucideIcons.chevronRight,
              size: 16,
              color: AppColors.iceTextMuted,
            ),
          ],
        ),
      ),
    );
  }
}
