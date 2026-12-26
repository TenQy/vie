import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/app_header.dart';
import 'package:vie/core/widgets/ice_background.dart';
import 'package:vie/features/finances/domain/entities/category_entity.dart';
import 'package:vie/features/finances/presentation/controllers/finances_providers.dart';
import 'package:vie/features/finances/presentation/utils/finances_visuals.dart';
import 'package:vie/features/finances/presentation/widgets/settings/category_form_sheet.dart';

/// Compact 3-column frosted grid to view, customize, and add categories.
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
    final transactions =
        ref.watch(financeTransactionsProvider).valueOrNull ?? const [];
    final items = all.where((c) => c.type == _tab).toList();
    final counts = <String, int>{};
    for (final tx in transactions) {
      final id = tx.categoryId;
      if (id != null) counts[id] = (counts[id] ?? 0) + 1;
    }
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
        body: ListView(
          padding: EdgeInsets.fromLTRB(16, topPadding + 10, 16, 40),
          children: [
            _CategoryTabBar(
              selected: _tab,
              onChanged: (next) => setState(() => _tab = next),
            ),
            const SizedBox(height: 16),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 190),
              child: GridView.builder(
                key: ValueKey(_tab),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                itemCount: items.length + 1,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.98,
                ),
                itemBuilder: (_, index) {
                  if (index == items.length) {
                    return _AddCategoryTile(
                      onTap: () => showCategoryFormSheet(
                        context,
                        initialType: _tab,
                        nextOrderIndex: nextOrder,
                      ),
                    );
                  }
                  final category = items[index];
                  return _CategoryGridTile(
                    category: category,
                    usageCount: counts[category.id] ?? 0,
                    onTap: () => showCategoryFormSheet(
                      context,
                      initialType: _tab,
                      existing: category,
                    ),
                  );
                },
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

class _CategoryGridTile extends StatelessWidget {
  final CategoryEntity category;
  final int usageCount;
  final VoidCallback onTap;

  const _CategoryGridTile({
    required this.category,
    required this.usageCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = FinancesVisuals.parseColor(category.colorHex);
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              color.withValues(alpha: 0.10),
              Colors.white.withValues(alpha: 0.025),
            ],
          ),
          border: Border.all(
            color: color.withValues(alpha: 0.22),
            width: 0.8,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    color.withValues(alpha: 0.24),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Icon(
                FinancesVisuals.iconForKey(category.iconKey),
                size: 19,
                color: color,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              category.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTypography.bodyLarge.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.iceTextPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              usageCount == 0 ? 'Sin uso' : '$usageCount mov.',
              style: AppTypography.labelSmall.copyWith(
                fontSize: 10,
                color: AppColors.iceTextMuted.withValues(alpha: 0.85),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddCategoryTile extends StatelessWidget {
  final VoidCallback onTap;

  const _AddCategoryTile({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: Colors.white.withValues(alpha: 0.025),
          border: Border.all(
            color: AppColors.frostMist.withValues(alpha: 0.14),
            width: 0.8,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              LucideIcons.plus,
              size: 20,
              color: AppColors.iceBlue,
            ),
            const SizedBox(height: 6),
            Text(
              'Nueva',
              style: AppTypography.labelSmall.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.iceTextSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
