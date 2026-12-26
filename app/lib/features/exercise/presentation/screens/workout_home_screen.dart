import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/utils/date_helpers.dart';
import 'package:vie/core/widgets/app_bottom_nav_bar.dart';
import 'package:vie/core/widgets/app_header.dart';
import 'package:vie/core/widgets/empty_state.dart';
import 'package:vie/features/exercise/domain/entities/routine_entity.dart';
import 'package:vie/features/exercise/domain/entities/workout_session_entity.dart';
import 'package:vie/features/exercise/presentation/controllers/active_workout_controller.dart';
import 'package:vie/features/exercise/presentation/controllers/routine_list_controller.dart';
import 'package:vie/features/exercise/presentation/providers/workout_repository_provider.dart';
import 'package:vie/features/exercise/presentation/widgets/home/home.dart';
import 'package:vie/features/exercise/presentation/screens/active_workout_screen.dart';
import 'package:vie/features/exercise/presentation/screens/routine_editor_screen.dart';
import 'package:vie/features/exercise/presentation/screens/workout_settings_screen.dart';

class WorkoutHomeScreen extends ConsumerWidget {
  const WorkoutHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeSessionAsync = ref.watch(activeSessionStreamProvider);
    final routinesAsync = ref.watch(routinesStreamProvider);

    return Scaffold(
      appBar: AppHeader(
        title: 'Entrenamiento',
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.settings),
            tooltip: 'Gestión de rutinas',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const WorkoutSettingsScreen()),
            ),
          ),
        ],
      ),
      body: routinesAsync.when(
        data: (routines) => _buildContent(context, ref, routines, activeSessionAsync),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error al cargar rutinas: $err')),
      ),
      bottomNavigationBar: const AppBottomNavBar(),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    List<RoutineEntity> routines,
    AsyncValue activeSessionAsync,
  ) {
    final currentDay = DateHelpers.currentDayOfWeek;
    final scheduledRoutine = routines
        .where((r) => r.targetDay == currentDay)
        .firstOrNull ??
        routines.firstOrNull;

    final activeBanner = activeSessionAsync.maybeWhen(
      data: (session) {
        if (session == null) return const SizedBox.shrink();
        return ActiveSessionBanner(
          session: session,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ActiveWorkoutScreen(session: session),
            ),
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );

    if (scheduledRoutine == null) {
      return Column(
        children: [
          activeBanner,
          Expanded(
            child: EmptyState(
              icon: LucideIcons.dumbbell,
              title: 'No hay rutina programada para hoy',
              description:
                  'Crea tu primera plantilla para comenzar a registrar tus entrenamientos.',
              action: ElevatedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const RoutineEditorScreen(),
                  ),
                ),
                icon: const Icon(LucideIcons.plus),
                label: const Text('Crear Primera Rutina'),
              ),
            ),
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 12),
      children: [
        activeBanner,
        _buildScheduledRoutineSection(
          context,
          ref,
          scheduledRoutine,
          activeSessionAsync.valueOrNull,
        ),
      ],
    );
  }

  Widget _buildScheduledRoutineSection(
    BuildContext context,
    WidgetRef ref,
    RoutineEntity routine,
    WorkoutSessionEntity? activeSession,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RoutineOverviewCard(
            routine: routine,
            isWorkoutActive: activeSession != null,
            onStartWorkout: () =>
                _handleRoutineAction(context, ref, routine, activeSession),
          ),
          const SizedBox(height: 24),
          Text(
            'Ejercicios programados (${routine.exercises.length})',
            style: AppTypography.titleMedium,
          ),
          const SizedBox(height: 12),
          ...routine.exercises.map((ex) => ExerciseCard(exercise: ex)),
        ],
      ),
    );
  }

  void _handleRoutineAction(
    BuildContext context,
    WidgetRef ref,
    RoutineEntity routine,
    WorkoutSessionEntity? activeSession,
  ) async {
    if (activeSession != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ActiveWorkoutScreen(session: activeSession),
        ),
      );
      return;
    }

    await ref
        .read(activeWorkoutControllerProvider.notifier)
        .startWorkoutFromRoutine(routine);

    final session = await ref.read(workoutRepositoryProvider).getActiveSession();
    if (session != null && context.mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ActiveWorkoutScreen(session: session),
        ),
      );
    }
  }
}
