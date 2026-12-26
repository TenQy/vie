import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vie/core/database/database_provider.dart';
import 'package:vie/features/finances/data/repositories/finances_repository_impl.dart';
import 'package:vie/features/finances/domain/repositories/finances_repository.dart';

final financesRepositoryProvider = Provider<FinancesRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return FinancesRepositoryImpl(db);
});
