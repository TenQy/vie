import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vie/core/database/database_provider.dart';
import 'package:vie/features/exercise/data/repositories/workout_repository_impl.dart';
import 'package:vie/features/exercise/domain/repositories/workout_repository.dart';

final workoutRepositoryProvider = Provider<WorkoutRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return WorkoutRepositoryImpl(db);
});
