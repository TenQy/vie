import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/database_provider.dart';
import '../../data/repositories/finances_repository_impl.dart';
import '../../domain/repositories/finances_repository.dart';

final financesRepositoryProvider = Provider<FinancesRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return FinancesRepositoryImpl(db);
});
