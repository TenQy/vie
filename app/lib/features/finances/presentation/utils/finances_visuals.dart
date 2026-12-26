import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';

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

class PocketIconOption {
  final String key;
  final String label;
  final String colorHex;

  const PocketIconOption(this.key, this.label, this.colorHex);
}

class PocketIconGroup {
  final String title;
  final List<PocketIconOption> icons;

  const PocketIconGroup(this.title, this.icons);
}

abstract final class FinancesVisuals {
  static const List<PocketIconOption> quickPocketIcons = [
    PocketIconOption('piggy_bank', 'Ahorro', '8ED4B8'),
    PocketIconOption('shield', 'Crédito', 'B3A4E8'),
    PocketIconOption('gift', 'Regalos', 'E6B2C6'),
    PocketIconOption('christmas', 'Navidad', '9BC7E8'),
    PocketIconOption('sparkles', 'Meta', '96D6A6'),
  ];

  static const List<PocketIconGroup> pocketIconGroups = [
    PocketIconGroup('Finanzas y ahorro', [
      PocketIconOption('piggy_bank', 'Ahorro', '8ED4B8'),
      PocketIconOption('vault', 'Bóveda', '9BC7E8'),
      PocketIconOption('shield', 'Crédito', 'B3A4E8'),
      PocketIconOption('trending_up', 'Inversión', '96D6A6'),
      PocketIconOption('umbrella', 'Emergencia', 'A7B8E8'),
    ]),
    PocketIconGroup('Fechas y personas', [
      PocketIconOption('christmas', 'Navidad', '9BC7E8'),
      PocketIconOption('gift', 'Regalos', 'E6B2C6'),
      PocketIconOption('love', 'Amor', 'E59494'),
      PocketIconOption('paw_print', 'Mascotas', 'EBB082'),
      PocketIconOption('baby', 'Familia', 'C99EB2'),
    ]),
    PocketIconGroup('Vida diaria y metas', [
      PocketIconOption('home', 'Casa', 'EBB082'),
      PocketIconOption('car', 'Auto', '7E9BB8'),
      PocketIconOption('plane', 'Viaje', '7BBCE8'),
      PocketIconOption('graduation_cap', 'Estudio', 'A7B8E8'),
      PocketIconOption('health', 'Salud', 'DC858F'),
    ]),
    PocketIconGroup('Gustos y estilo', [
      PocketIconOption('laptop', 'Tech', '86CFD6'),
      PocketIconOption('shopping_bag', 'Compras', 'E8CE8E'),
      PocketIconOption('gamepad', 'Juegos', 'C4A4E0'),
      PocketIconOption('music', 'Música', 'D6A0CE'),
      PocketIconOption('sparkles', 'Meta', '96D6A6'),
    ]),
    PocketIconGroup('Otros', [
      PocketIconOption('utensils', 'Comida', 'EBB082'),
      PocketIconOption('coffee', 'Salidas', 'E8CE8E'),
      PocketIconOption('shirt', 'Ropa', 'B3A4E8'),
      PocketIconOption('dumbbell', 'Gym', '8ED4B8'),
      PocketIconOption('wrench', 'Taller', 'A7B6C8'),
    ]),
    PocketIconGroup('Transporte y pagos', [
      PocketIconOption('bus', 'Transporte', '7BBCE8'),
      PocketIconOption('repeat', 'Suscrip.', 'B3A4E8'),
      PocketIconOption('credit_card', 'Tarjeta', 'A7B8E8'),
      PocketIconOption('droplet', 'Agua', '86CFD6'),
      PocketIconOption('zap', 'Servicios', 'E8CE8E'),
    ]),
    PocketIconGroup('Ingresos y varios', [
      PocketIconOption('briefcase', 'Sueldo', '96D6A6'),
      PocketIconOption('hand_coins', 'Cobro', '9BC7E8'),
      PocketIconOption('wallet', 'Cartera', '9BC7E8'),
      PocketIconOption('plus_circle', 'Extra', 'A7B8E8'),
      PocketIconOption('tag', 'Otros', 'A7B6C8'),
    ]),
  ];

  static final List<PocketIconOption> pocketIcons = [
    for (final group in pocketIconGroups) ...group.icons,
  ];

  static String normalizeIconKey(String key) {
    return key == 'heart' ? 'health' : key;
  }

  static PocketIconOption pocketIconByKey(String key) {
    final normalized = normalizeIconKey(key);
    return pocketIcons.where((i) => i.key == normalized).firstOrNull ??
        PocketIconOption(key, 'Icono', '9BC7E8');
  }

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

  static const List<String> quickColorHex = [
    '9BC7E8', '7BBCE8', 'B3A4E8', '8ED4B8', 'A7B6C8',
  ];

  static Color parseColor(String hex, {Color fallback = AppColors.iceBlue}) {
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
      'vault' => LucideIcons.vault,
      'shield' => LucideIcons.shieldCheck,
      'car' => LucideIcons.car,
      'home' => LucideIcons.home,
      'plane' => LucideIcons.plane,
      'graduation_cap' => LucideIcons.graduationCap,
      'laptop' => LucideIcons.laptop,
      'sparkles' => LucideIcons.sparkles,
      'utensils' => LucideIcons.utensils,
      'repeat' => LucideIcons.repeat,
      'gift' => LucideIcons.gift,
      'love' => LucideIcons.heart,
      'christmas' => LucideIcons.snowflake,
      'health' => LucideIcons.heartPulse,
      'trending_up' => LucideIcons.trendingUp,
      'umbrella' => LucideIcons.umbrella,
      'paw_print' => LucideIcons.pawPrint,
      'baby' => LucideIcons.baby,
      'music' => LucideIcons.music,
      'coffee' => LucideIcons.coffee,
      'shirt' => LucideIcons.shirt,
      'dumbbell' => LucideIcons.dumbbell,
      'wrench' => LucideIcons.wrench,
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
      AccountType.institution => LucideIcons.landmark,
      AccountType.debit => LucideIcons.wallet,
      AccountType.prepaid => LucideIcons.bus,
      AccountType.credit => LucideIcons.creditCard,
    };
  }

  static String defaultIconKeyForAccountType(AccountType type) {
    return switch (type) {
      AccountType.cash => 'banknote',
      AccountType.institution => 'landmark',
      AccountType.debit => 'wallet',
      AccountType.prepaid => 'bus',
      AccountType.credit => 'credit_card',
    };
  }

  static Color colorForTransactionType(TransactionType type) {
    return switch (type) {
      TransactionType.expense => AppColors.iceCoral,
      TransactionType.income => AppColors.iceEmerald,
      TransactionType.refund => AppColors.iceBlue,
      TransactionType.transfer => AppColors.iceBlue,
      TransactionType.creditPayment => AppColors.iceLavender,
      TransactionType.adjustment => AppColors.iceDebtAmber,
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
