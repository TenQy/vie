import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:vie/core/theme/app_colors.dart';
import 'package:vie/core/widgets/app_bottom_nav_bar.dart';
import 'package:vie/core/widgets/ice_background.dart';
import 'package:vie/core/widgets/vie_logo_mark.dart';
import 'package:vie/features/finances/presentation/controllers/finances_providers.dart';
import 'package:vie/features/finances/presentation/widgets/shared/transaction_form_sheet.dart';
import 'package:vie/features/finances/presentation/screens/accounts_screen.dart';
import 'package:vie/features/finances/presentation/screens/finances_home_screen.dart';
import 'package:vie/features/finances/presentation/screens/transactions_screen.dart';

class FinancesShellScreen extends ConsumerStatefulWidget {
  const FinancesShellScreen({super.key});

  @override
  ConsumerState<FinancesShellScreen> createState() =>
      _FinancesShellScreenState();
}

class _FinancesShellScreenState extends ConsumerState<FinancesShellScreen> {
  int _tabIndex = 0;

  static final _navItems = [
    AppNavItem(
      icon: LucideIcons.snowflake,
      label: 'Inicio',
      iconBuilder: (selected) => VieNavLogoIcon(
        selected: selected,
        inactiveColor: AppColors.iceTextMuted,
      ),
    ),
    const AppNavItem(icon: LucideIcons.creditCard, label: 'Cuentas'),
    const AppNavItem(icon: LucideIcons.scrollText, label: 'Historial'),
  ];

  @override
  Widget build(BuildContext context) {
    // Trigger one-time default category seeding.
    ref.watch(financesInitProvider);

    final pages = [
      FinancesHomeScreen(onOpenAccounts: () => setState(() => _tabIndex = 1)),
      const AccountsScreen(),
      const TransactionsScreen(),
    ];

    return IceBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        body: IndexedStack(index: _tabIndex, children: pages),
        bottomNavigationBar: AppBottomNavBar(
          currentIndex: _tabIndex,
          items: _navItems,
          onTap: (index) => setState(() => _tabIndex = index),
          onPrimaryAction: () => showTransactionFormSheet(context),
          primaryActionTooltip: 'Anotar movimiento',
        ),
      ),
    );
  }
}
