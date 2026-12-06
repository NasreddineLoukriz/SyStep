import 'package:flutter_test/flutter_test.dart';
import 'package:systep/src/core/domain/entities/action.dart';
import 'package:systep/src/core/domain/entities/extracted_action.dart';
import 'package:systep/src/core/domain/entities/gentle_pattern.dart';
import 'package:systep/src/core/domain/entities/habit.dart';
import 'package:systep/src/core/domain/ports/habit_detection_port.dart';
import 'package:systep/src/features/dialogue/logic/session_recorder.dart';
import 'package:systep/src/features/privacy/logic/cubit/reflection_deletion_cubit.dart';
import 'package:systep/src/features/privacy/logic/cubit/reflection_deletion_state.dart';

import '../../../helpers/fakes.dart';

void main() {
  late MemoryEncryptedStorage storage;
  late SessionRecorder recorder;
  late _RecordingHabitDetectionPort habitDetection;
  late ReflectionDeletionCubit cubit;
  var gentlePatternRefreshes = 0;

  setUp(() {
    storage = MemoryEncryptedStorage();
    recorder = SessionRecorder(() => storage);
    habitDetection = _RecordingHabitDetectionPort();
    gentlePatternRefreshes = 0;
    cubit = ReflectionDeletionCubit(
      recorder: recorder,
      habitDetection: () => habitDetection,
      refreshGentlePatterns: () async {
        gentlePatternRefreshes += 1;
      },
    );
  });

  tearDown(() => cubit.close());

  Future<SessionSnapshot> record() => recorder.record(
    original: 'A private reflection',
    redacted: 'A private [REFLECTION]',
    replyRedacted: 'A reply',
    reply: 'A reply',
  );

  test('keeps a persisted reflection until deletion is confirmed', () async {
    final snapshot = await record();

    await cubit.load();
    cubit.requestConfirmation();

    expect(cubit.state, isA<ReflectionDeletionAwaitingConfirmation>());
    expect(storage.data, contains('session_${snapshot.id}'));

    cubit.cancelConfirmation();

    expect(cubit.state, isA<ReflectionDeletionReady>());
    expect(storage.data, contains('session_${snapshot.id}'));
  });

  test(
    'removes action provenance before refreshing after confirmed deletion',
    () async {
      final snapshot = await record();

      await cubit.load();
      cubit.requestConfirmation();
      await cubit.confirmDeletion();

      final state = cubit.state as ReflectionDeletionSucceeded;
      expect(state.reflectionId, snapshot.id);
      expect(state.nextSession, isNull);
      expect(storage.data, isNot(contains('session_${snapshot.id}')));
      expect(habitDetection.removedReflectionIds, [snapshot.id]);
      expect(gentlePatternRefreshes, 1);
    },
  );

  test('keeps session-deletion failure visible and retries it', () async {
    final snapshot = await record();
    storage.failDeletes = true;

    await cubit.load();
    cubit.requestConfirmation();
    await cubit.confirmDeletion();

    expect(cubit.state, isA<ReflectionDeletionFailed>());
    expect(storage.data, contains('session_${snapshot.id}'));
    expect(habitDetection.removedReflectionIds, isEmpty);
    expect(gentlePatternRefreshes, 0);

    storage.failDeletes = false;
    await cubit.retry();

    final state = cubit.state as ReflectionDeletionSucceeded;
    expect(state.reflectionId, snapshot.id);
    expect(storage.data, isNot(contains('session_${snapshot.id}')));
    expect(habitDetection.removedReflectionIds, [snapshot.id]);
    expect(gentlePatternRefreshes, 1);
  });

  test(
    'keeps provenance-removal failure visible and retries only cleanup',
    () async {
      final snapshot = await record();
      habitDetection.failRemoval = true;

      await cubit.load();
      cubit.requestConfirmation();
      await cubit.confirmDeletion();

      final failedState = cubit.state as ReflectionDeletionFailed;
      expect(failedState.acceptedReflectionId, snapshot.id);
      expect(storage.data, isNot(contains('session_${snapshot.id}')));
      expect(habitDetection.removedReflectionIds, [snapshot.id]);
      expect(gentlePatternRefreshes, 0);

      habitDetection.failRemoval = false;
      await cubit.retry();

      final succeededState = cubit.state as ReflectionDeletionSucceeded;
      expect(succeededState.reflectionId, snapshot.id);
      expect(habitDetection.removedReflectionIds, [snapshot.id, snapshot.id]);
      expect(gentlePatternRefreshes, 1);
    },
  );
}

class _RecordingHabitDetectionPort extends HabitDetectionPort {
  final List<String> removedReflectionIds = <String>[];
  bool failRemoval = false;

  @override
  Future<void> removeActionsForReflection(String reflectionId) async {
    removedReflectionIds.add(reflectionId);
    if (failRemoval) throw StateError('encrypted storage unavailable');
  }

  @override
  Future<List<ExtractedAction>> extractActions({
    required String reflection,
    required DateTime reflectedAt,
  }) => throw UnimplementedError();

  @override
  Future<void> saveAcceptedActions({
    required String reflectionId,
    required DateTime reflectedAt,
    required Iterable<ExtractedAction> accepted,
  }) => throw UnimplementedError();

  @override
  Future<List<GentlePattern>> detectGentlePatterns({
    required DateTime evaluatedAt,
  }) => throw UnimplementedError();

  @override
  Future<void> hidePattern(String patternId) => throw UnimplementedError();

  @override
  Future<void> restorePattern(String patternId) => throw UnimplementedError();

  @override
  Future<Set<String>> loadHiddenPatternIds() => throw UnimplementedError();

  @override
  Future<List<Habit>> detectHabits() => throw UnimplementedError();

  @override
  Future<void> recordAction(Action action) => throw UnimplementedError();

  @override
  Future<void> updateHabitStatistics() => throw UnimplementedError();

  @override
  Future<void> removeStaleHabits() => throw UnimplementedError();

  @override
  Future<List<Action>> getAllActions() => throw UnimplementedError();

  @override
  Future<List<Action>> getActionsByDays(int days) => throw UnimplementedError();
}
