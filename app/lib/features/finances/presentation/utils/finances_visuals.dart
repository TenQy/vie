import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/theme.dart';
import '../../domain/entities/account_entity.dart';
import '../../domain/entities/transaction_entity.dart';

abstract final class FinancesVisuals {
  static const List<String> colorPaletteHex = [
    '9BC7E8', // Hielo pastel (Vie)
    'B3A4E8', // Morado pastel (Nu)
    '7BBCE8', // Celeste (Mercado Pago)
    '6E9BD4', // Azul banco (BBVA / Citibanamex)
    '8ED4B8', // Menta (Urbani)
    '96D6A6', // Esmeralda (Efectivo)
    'E59494', // Coral / Rojo suave (Santander / HSBC)
    'DC858F', // Carmesí pastel (Banorte)
    'EBB082', // Naranja suave (Hey / Otros)
    'E8CE8E', // Ámbar pastel (Oxxo / Spin)
    'E6B2C6', // Rosa pastel
    'A7B6C8', // Grafito frío
  ];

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
