import 'package:vie/features/finances/domain/entities/transaction_entity.dart';

class QuickTemplateEntity {
  final String id;
  final String title;
  final TransactionType type;
  final int amountCents;
  final String? sourceAccountId;
  final String? sourcePocketId;
  final String? destinationAccountId;
  final String? destinationPocketId;
  final String? categoryId;
  final String iconKey;
  final int orderIndex;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String syncStatus;

  const QuickTemplateEntity({
    required this.id,
    required this.title,
    required this.type,
    required this.amountCents,
    this.sourceAccountId,
    this.sourcePocketId,
    this.destinationAccountId,
    this.destinationPocketId,
    this.categoryId,
    this.iconKey = 'zap',
    this.orderIndex = 0,
    required this.createdAt,
    required this.updatedAt,
    this.syncStatus = 'pending',
  });
}
