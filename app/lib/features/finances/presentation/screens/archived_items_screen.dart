import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/ice_background.dart';
import '../../../../core/widgets/ice_toast.dart';
import '../../../../core/widgets/money_text.dart';
import '../../domain/entities/account_entity.dart';
import '../../domain/entities/pocket_entity.dart';
import '../controllers/finances_providers.dart';
import '../providers/finances_repository_provider.dart';
import '../utils/finances_visuals.dart';

/// Displays archived accounts/cards and pockets with 1-tap restore.
class ArchivedItemsScreen extends ConsumerWidget {
  const ArchivedItemsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final archivedAccounts =
        ref.watch(archivedAccountsProvider).valueOrNull ?? const [];
    final archivedPockets =
        ref.watch(archivedPocketsProvider).valueOrNull ?? const [];
    final allAccounts =
        ref.watch(allAccountsIncludingArchivedProvider).valueOrNull ?? const [];
    final accountNames = {for (final a in allAccounts) a.id: a.name};
    final topPadding = MediaQuery.paddingOf(context).top + 58;
    final empty = archivedAccounts.isEmpty && archivedPockets.isEmpty;

    return IceBackground(
      child: IceScrollHeaderScaffold(
        title: 'Archivados',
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
          children: empty
              ? [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 48),
                    child: Text(
                      'No tienes cuentas ni apartados archivados.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyMedium,
                    ),
                  ),
                ]
              : [
                  if (archivedAccounts.isNotEmpty) ...[
                    const _SectionLabel('Cuentas y tarjetas'),
                    const SizedBox(height: 8),
                    _GlassGroup(
                      children: [
                        for (final account in archivedAccounts)
                          _ArchivedRow(
                            icon: FinancesVisuals.iconForKey(account.iconKey),
                            color: FinancesVisuals.parseColor(account.colorHex),
                            title: account.name,
                            subtitle: _accountSubtitle(account, accountNames),
                            balanceCents: account.type == AccountType.institution
                                ? null
                                : account.balanceCents,
                            onRestore: () => _restoreAccount(
                              context,
                              ref,
                              account,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                  ],
                  if (archivedPockets.isNotEmpty) ...[
                    const _SectionLabel('Apartados'),
                    const SizedBox(height: 8),
                    _GlassGroup(
                      children: [
                        for (final pocket in archivedPockets)
                          _ArchivedRow(
                            icon: FinancesVisuals.iconForKey(pocket.iconKey),
                            color: FinancesVisuals.parseColor(pocket.colorHex),
                            title: pocket.name,
                            subtitle:
                                accountNames[pocket.accountId] ?? 'Cuenta',
                            balanceCents: pocket.balanceCents,
                            onRestore: () => _restorePocket(
                              context,
                              ref,
                              pocket,
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
        ),
      ),
    );
  }

  String _accountSubtitle(AccountEntity account, Map<String, String> names) {
    final parent = account.parentAccountId == null
        ? null
        : names[account.parentAccountId!];
    if (parent != null) return '$parent · ${account.type.label}';
    return account.type.label;
  }

  Future<void> _restoreAccount(
    BuildContext context,
    WidgetRef ref,
    AccountEntity account,
  ) async {
    try {
      await ref.read(financesRepositoryProvider).restoreAccount(account.id);
      if (!context.mounted) return;
      showIceToast(
        context,
        message: 'Restaurada: ${account.name}',
        icon: LucideIcons.rotateCcw,
        accent: AppColors.iceEmerald,
      );
    } catch (_) {
      if (!context.mounted) return;
      showIceToast(
        context,
        message: 'No se pudo restaurar "${account.name}".',
        icon: LucideIcons.triangleAlert,
        accent: AppColors.iceCoral,
      );
    }
  }

  Future<void> _restorePocket(
    BuildContext context,
    WidgetRef ref,
    PocketEntity pocket,
  ) async {
    try {
      await ref.read(financesRepositoryProvider).restorePocket(pocket.id);
      if (!context.mounted) return;
      showIceToast(
        context,
        message: 'Restaurado: ${pocket.name}',
        icon: LucideIcons.rotateCcw,
        accent: AppColors.iceEmerald,
      );
    } catch (_) {
      if (!context.mounted) return;
      showIceToast(
        context,
        message: 'No se pudo restaurar "${pocket.name}".',
        icon: LucideIcons.triangleAlert,
        accent: AppColors.iceCoral,
      );
    }
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: AppTypography.labelSmall.copyWith(
          color: AppColors.iceTextMuted,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _GlassGroup extends StatelessWidget {
  final List<Widget> children;
  const _GlassGroup({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white.withValues(alpha: 0.035),
        border: Border.all(
          color: AppColors.frostMist.withValues(alpha: 0.09),
          width: 0.8,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              Divider(
                height: 0.6,
                thickness: 0.6,
                indent: 60,
                endIndent: 14,
                color: AppColors.frostMist.withValues(alpha: 0.08),
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _ArchivedRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final int? balanceCents;
  final VoidCallback onRestore;

  const _ArchivedRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    this.balanceCents,
    required this.onRestore,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.14),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyLarge.copyWith(
                    fontSize: 14.5,
                    color: AppColors.iceTextPrimary,
                  ),
                ),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.iceTextMuted,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    if (balanceCents != null) ...[
                      Text(
                        ' · ',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.iceTextMuted,
                          fontSize: 11,
                        ),
                      ),
                      MoneyText(
                        balanceCents!,
                        compactZeroDecimals: true,
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.iceTextSoft,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              HapticFeedback.lightImpact();
              onRestore();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              child: Text(
                'Restaurar',
                style: AppTypography.labelSmall.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.iceBlue,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
