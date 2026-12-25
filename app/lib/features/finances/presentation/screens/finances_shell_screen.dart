import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_bottom_nav_bar.dart';
import '../../../../core/widgets/ice_background.dart';
import '../controllers/finances_providers.dart';
import '../widgets/shared/transaction_form_sheet.dart';
import 'accounts_screen.dart';
import 'finances_home_screen.dart';
import 'transactions_screen.dart';

class FinancesShellScreen extends ConsumerStatefulWidget {
  const FinancesShellScreen({super.key});

  @override
  ConsumerState<FinancesShellScreen> createState() =>
      _FinancesShellScreenState();
}

class _FinancesShellScreenState extends ConsumerState<FinancesShellScreen> {
  int _tabIndex = 0;

  static const _navItems = [
    AppNavItem(icon: LucideIcons.layoutDashboard, label: 'Inicio'),
    AppNavItem(icon: LucideIcons.wallet, label: 'Cuentas'),
    AppNavItem(icon: LucideIcons.arrowLeftRight, label: 'Movimientos'),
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
        body: IndexedStack(index: _tabIndex, children: pages),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => showTransactionFormSheet(context),
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.background,
          icon: const Icon(LucideIcons.plus),
          label: const Text(
            'Anotar',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        bottomNavigationBar: AppBottomNavBar(
          currentIndex: _tabIndex,
          items: _navItems,
          onTap: (index) => setState(() => _tabIndex = index),
        ),
      ),
    );
  }
}
