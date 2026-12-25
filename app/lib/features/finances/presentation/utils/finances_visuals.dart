import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/theme.dart';
import '../../domain/entities/account_entity.dart';
import '../../domain/entities/transaction_entity.dart';

class FinanceColorOption {
  final String hex;
  final String label;

  const FinanceColorOption(this.hex, this.label);
}

class FinanceColorGroup {
  final String title;
  final List<FinanceColorOption> colors;

  const FinanceColorGroup(this.title, this.colors);
}

abstract final class FinancesVisuals {
  static const List<FinanceColorGroup> colorGroups = [
    FinanceColorGroup('Fríos', [
      FinanceColorOption('9BC7E8', 'Hielo'),
      FinanceColorOption('7BBCE8', 'Celeste'),
      FinanceColorOption('6E9BD4', 'Azul'),
      FinanceColorOption('7E9BB8', 'Acero'),
      FinanceColorOption('A7B8E8', 'Ártico'),
    ]),
    FinanceColorGroup('Morados y rosas', [
      FinanceColorOption('B3A4E8', 'Lavanda'),
      FinanceColorOption('C4A4E0', 'Lila'),
      FinanceColorOption('D6A0CE', 'Orquídea'),
      FinanceColorOption('E6B2C6', 'Rosa'),
      FinanceColorOption('C99EB2', 'Malva'),
    ]),
    FinanceColorGroup('Verdes', [
      FinanceColorOption('8ED4B8', 'Menta'),
      FinanceColorOption('86CFD6', 'Agua'),
      FinanceColorOption('96D6A6', 'Esmeralda'),
      FinanceColorOption('9EC2A8', 'Salvia'),
      FinanceColorOption('B8D69B', 'Pistache'),
    ]),
    FinanceColorGroup('Cálidos y neutros', [
      FinanceColorOption('E59494', 'Coral'),
      FinanceColorOption('DC858F', 'Carmesí'),
      FinanceColorOption('EBB082', 'Durazno'),
      FinanceColorOption('E8CE8E', 'Ámbar'),
      FinanceColorOption('A7B6C8', 'Grafito'),
    ]),
  ];

  static const List<String> colorPaletteHex = [
    '9BC7E8', '7BBCE8', '6E9BD4', '7E9BB8', 'A7B8E8',
    'B3A4E8', 'C4A4E0', 'D6A0CE', 'E6B2C6', 'C99EB2',
    '8ED4B8', '86CFD6', '96D6A6', '9EC2A8', 'B8D69B',
    'E59494', 'DC858F', 'EBB082', 'E8CE8E', 'A7B6C8',
  ];

  static const List<String> quickColorHex = [
    '9BC7E8', '7BBCE8', 'B3A4E8', '8ED4B8', 'A7B6C8',
  ];

  static String colorLabelFor(String hex) {
    final normalized = hex.replaceAll('#', '').toUpperCase();
    for (final group in colorGroups) {
      for (final option in group.colors) {
        if (option.hex.toUpperCase() == normalized) return option.label;
      }
    }
    return 'Personal';
  }

  static Color parseColor(String hex, {Color fallback = AppColors.primary}) {
    final cleaned = hex.replaceAll('#', '').trim();
    if (cleaned.length != 6 && cleaned.length != 8) return fallback;
    final fullHex = cleaned.length == 6 ? 'FF$cleaned' : cleaned;
    final value = int.tryParse(fullHex, radix: 16);
    if (value == null) return fallback;
    return Color(value);
  }

  static IconData iconForKey(String key) {
    return switch (key) {
      'wallet' => LucideIcons.wallet,
      'banknote' => LucideIcons.banknote,
      'credit_card' => LucideIcons.creditCard,
      'bus' => LucideIcons.bus,
      'landmark' => LucideIcons.landmark,
      'piggy_bank' => LucideIcons.piggyBank,
      'shield' => LucideIcons.shieldCheck,
      'utensils' => LucideIcons.utensils,
      'repeat' => LucideIcons.repeat,
      'gift' => LucideIcons.gift,
      'gamepad' => LucideIcons.gamepad2,
      'heart' => LucideIcons.heartPulse,
      'briefcase' => LucideIcons.briefcase,
      'hand_coins' => LucideIcons.coins,
      'plus_circle' => LucideIcons.plusCircle,
      'droplet' => LucideIcons.droplet,
      'shopping_bag' => LucideIcons.shoppingBag,
      'zap' => LucideIcons.zap,
      _ => LucideIcons.tag,
    };
  }

  static IconData defaultIconForAccountType(AccountType type) {
    return switch (type) {
      AccountType.cash => LucideIcons.banknote,
      AccountType.debit => LucideIcons.wallet,
      AccountType.prepaid => LucideIcons.bus,
      AccountType.credit => LucideIcons.creditCard,
    };
  }

  static String defaultIconKeyForAccountType(AccountType type) {
    return switch (type) {
      AccountType.cash => 'banknote',
      AccountType.debit => 'wallet',
      AccountType.prepaid => 'bus',
      AccountType.credit => 'credit_card',
    };
  }

  static Color colorForTransactionType(TransactionType type) {
    return switch (type) {
      TransactionType.expense => AppColors.error,
      TransactionType.income => AppColors.success,
      TransactionType.refund => AppColors.secondary,
      TransactionType.transfer => AppColors.primary,
      TransactionType.creditPayment => AppColors.legs,
      TransactionType.adjustment => AppColors.warning,
    };
  }

  static IconData iconForTransactionType(TransactionType type) {
    return switch (type) {
      TransactionType.expense => LucideIcons.arrowUpRight,
      TransactionType.income => LucideIcons.arrowDownLeft,
      TransactionType.refund => LucideIcons.rotateCcw,
      TransactionType.transfer => LucideIcons.arrowLeftRight,
      TransactionType.creditPayment => LucideIcons.creditCard,
      TransactionType.adjustment => LucideIcons.slidersHorizontal,
    };
  }
}
