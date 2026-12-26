import 'package:material_ui/material_ui.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:vie/core/services/workout_foreground_service.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/app_header.dart';
import 'package:vie/features/exercise/domain/entities/set_record_entity.dart';
import 'package:vie/features/exercise/domain/entities/workout_session_entity.dart';
import 'package:vie/features/exercise/presentation/controllers/active_workout_controller.dart';
import 'package:vie/features/exercise/presentation/controllers/rest_timer_controller.dart';
import 'package:vie/features/exercise/presentation/widgets/active/active.dart';
import 'package:vie/features/exercise/presentation/widgets/shared/shared.dart';

class ActiveWorkoutScreen extends ConsumerStatefulWidget {
  final WorkoutSessionEntity session;

  const ActiveWorkoutScreen({super.key, required this.session});

  @override
  ConsumerState<ActiveWorkoutScreen> createState() =>
      _ActiveWorkoutScreenState();
}

class _ActiveWorkoutScreenState extends ConsumerState<ActiveWorkoutScreen>
    with WidgetsBindingObserver {
  int _currentSetIndex = 0;
  String? _lastCompletedSetId;

  @override
  void initState() {
    super.initState();
    final firstPending = widget.session.sets.indexWhere((s) => !s.isCompleted);
    if (firstPending != -1) _currentSetIndex = firstPending;
    WidgetsBinding.instance.addObserver(this);
    FlutterForegroundTask.addTaskDataCallback(_onReceiveTaskData);
    WorkoutForegroundService.requestPermission();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    FlutterForegroundTask.removeTaskDataCallback(_onReceiveTaskData);
    if (ref.read(restTimerProvider).remainingSeconds <= 0) {
      WorkoutForegroundService.stop();
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        ref.read(restTimerProvider).remainingSeconds <= 0) {
      WorkoutForegroundService.stop();
    }
  }

  void _onReceiveTaskData(dynamic data) {
    if (data is! String) return;
    final t = ref.read(restTimerProvider.notifier);
    if (data == 'add_30s') t.add30Seconds();
    if (data == 'toggle_pause') t.togglePause();
    if (data == 'skip_rest') t.stop();
  }

  @override
  Widget build(BuildContext context) {
    final liveSessionAsync = ref.watch(activeSessionStreamProvider);
    final session = liveSessionAsync.valueOrNull ?? widget.session;
    final restTimer = ref.watch(restTimerProvider);

    if (session.sets.isEmpty) {
      return Scaffold(
        appBar: AppHeader(title: session.routineName),
        body: const Center(child: Text('No hay series configuradas.')),
      );
    }

    final safeIndex = _currentSetIndex.clamp(0, session.sets.length - 1);
    final currentSet = session.sets[safeIndex];

    Widget content;
    if (restTimer.remainingSeconds > 0) {
      final notifier = ref.read(restTimerProvider.notifier);
      content = Scaffold(
        appBar: _appBar(session.routineName, 'Cancelar descanso', () => _handleCancelRest(session)),
        body: RestTimerRingView(
          remainingSeconds: restTimer.remainingSeconds,
          totalSeconds: restTimer.totalSeconds,
          isRunning: restTimer.isRunning,
          nextSet: currentSet.isCompleted ? null : currentSet,
          onAdd30Seconds: notifier.add30Seconds,
          onAdd60Seconds: notifier.add60Seconds,
          onSubtract15Seconds: notifier.subtract15Seconds,
          onTogglePause: notifier.togglePause,
          onSkipRest: notifier.stop,
          onSetTime: notifier.setTime,
        ),
      );
    } else {
      final nextSet = (safeIndex + 1 < session.sets.length) ? session.sets[safeIndex + 1] : null;
      content = Scaffold(
        appBar: _appBar(session.routineName, 'Cancelar sesión', () => _confirmCancel(session.id)),
        body: ActiveWorkoutExerciseView(
          session: session,
          currentSet: currentSet,
          nextSet: nextSet,
          onCompleteSet: (reps, weight) {
            final nextTotal = nextSet == null
                ? null
                : session.sets.where((s) => s.exerciseName == nextSet.exerciseName).length;
            _handleCompleteSet(currentSet, reps, weight, session.sets.length, nextSet, nextTotal, session.id);
          },
          onSkipSet: () => _handleSkipSet(session.sets.length, session.id),
        ),
        bottomNavigationBar: ActiveWorkoutBottomBar(
          onFinish: () => _confirmFinish(session.id),
        ),
      );
    }

    return content;
  }

  PreferredSizeWidget _appBar(String t, String tip, VoidCallback fn) =>
      AppHeader(title: t, actions: [
        IconButton(icon: const Icon(LucideIcons.x, color: AppColors.error), tooltip: tip, onPressed: fn),
      ]);

  void _endWorkout(void Function(String) action, String id) {
    action(id);
    ref.read(restTimerProvider.notifier).stop();
    WorkoutForegroundService.stop();
    Navigator.pop(context);
  }

  void _confirmCancel(String id) => WorkoutDialogs.confirmCancel(
        context: context,
        onConfirm: () => _endWorkout(
            ref.read(activeWorkoutControllerProvider.notifier).cancelWorkout, id),
      );

  void _confirmFinish(String id, {bool isAllCompleted = false}) =>
      WorkoutDialogs.confirmFinish(
        context: context,
        isAllCompleted: isAllCompleted,
        onConfirm: () => _endWorkout(
            ref.read(activeWorkoutControllerProvider.notifier).finishWorkout, id),
      );

  void _handleCompleteSet(
    SetRecordEntity set, int reps, double weight, int total, SetRecordEntity? next, int? nextTotal, String sessionId,
  ) {
    _lastCompletedSetId = set.id;
    ref.read(activeWorkoutControllerProvider.notifier).completeSet(set, reps: reps, weight: weight);
    if (next == null) return _confirmFinish(sessionId, isAllCompleted: true);

    if (_currentSetIndex < total - 1) setState(() => _currentSetIndex++);
    final rest = set.restTimeSeconds > 0 ? set.restTimeSeconds : 90;
    ref.read(restTimerProvider.notifier).start(
          rest,
          nextExerciseName: next.exerciseName,
          nextSetNumber: next.setNumber,
          totalSetsForExercise: nextTotal,
          nextTargetReps: next.targetReps,
          nextTargetWeight: next.targetWeight,
        );
  }

  void _handleCancelRest(WorkoutSessionEntity session) =>
      WorkoutDialogs.confirmCancelRest(
        context: context,
        onConfirm: () {
          ref.read(restTimerProvider.notifier).stop();
          final id = _lastCompletedSetId;
          if (id == null) return;
          final idx = session.sets.indexWhere((s) => s.id == id);
          if (idx == -1) return;
          ref.read(activeWorkoutControllerProvider.notifier).revertSetCompletion(session.sets[idx]);
          setState(() {
            _currentSetIndex = idx;
            _lastCompletedSetId = null;
          });
        },
      );

  void _handleSkipSet(int totalSets, String sessionId) {
    if (_currentSetIndex < totalSets - 1) {
      setState(() => _currentSetIndex++);
    } else {
      _confirmFinish(sessionId);
    }
  }
}
