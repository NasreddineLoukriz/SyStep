import 'package:flutter_test/flutter_test.dart';
import 'package:systep/src/core/domain/entities/action.dart';
import 'package:systep/src/core/domain/entities/extracted_action.dart';
import 'package:systep/src/core/domain/entities/gentle_pattern.dart';
import 'package:systep/src/core/domain/entities/habit.dart';
import 'package:systep/src/core/domain/ports/habit_detection_port.dart';
import 'package:systep/src/features/habits/logic/cubit/gentle_patterns_cubit.dart';

void main() {
  final evaluatedAt = DateTime.utc(2026, 3, 15, 20, 30);

  test(
    'loads displayable observations without exposing source-record details',
    () async {
      final port = _RecordingHabitDetectionPort()
        ..patterns = [_pattern(id: 'pattern-1')];
      final cubit = GentlePatternsCubit(
        habitDetection: port,
        clock: () => evaluatedAt,
      );

      await cubit.loadPatterns();

      final patterns = _patternsFrom(cubit.state);
      expect(patterns, hasLength(1));
      expect(patterns.single.id, 'pattern-1');
      expect(patterns.single.observationKey, 'gentlePatternObservation');
      expect(port.evaluationTimes, [evaluatedAt]);

      await cubit.close();
    },
  );

  test('persists hide before reloading displayable observations', () async {
    final port = _RecordingHabitDetectionPort()
      ..patterns = [_pattern(id: 'pattern-1')];
    final cubit = GentlePatternsCubit(
      habitDetection: port,
      clock: () => evaluatedAt,
    );
    await cubit.loadPatterns();

    await cubit.hide('pattern-1');

    expect(port.operations, ['detect', 'hide:pattern-1', 'detect']);
    expect(_patternsFrom(cubit.state), isEmpty);

    await cubit.close();
  });

  test('keeps current observations and retries a failed hide', () async {
    final port = _RecordingHabitDetectionPort()
      ..patterns = [_pattern(id: 'pattern-1')];
    final cubit = GentlePatternsCubit(
      habitDetection: port,
      clock: () => evaluatedAt,
    );
    await cubit.loadPatterns();
    port.failHide = true;

    await cubit.hide('pattern-1');

    expect(_patternsFrom(cubit.state).single.id, 'pattern-1');
    port.failHide = false;
    await cubit.retry();

    expect(port.operations, [
      'detect',
      'hide:pattern-1',
      'hide:pattern-1',
      'detect',
    ]);
    expect(_patternsFrom(cubit.state), isEmpty);

    await cubit.close();
  });

  test('lists opaque IDs as restorable localized observations', () async {
    final port = _RecordingHabitDetectionPort()
      ..hiddenIds = const {'pattern-1'};
    final cubit = GentlePatternsCubit(
      habitDetection: port,
      clock: () => evaluatedAt,
    );

    final observations = await cubit.loadHiddenObservations();

    expect(observations, hasLength(1));
    expect(observations.single.id, 'pattern-1');
    expect(observations.single.observationKey, 'gentlePatternObservation');

    await cubit.close();
  });

  test(
    'restores state before reloading a pattern that still qualifies',
    () async {
      final port = _RecordingHabitDetectionPort();
      final cubit = GentlePatternsCubit(
        habitDetection: port,
        clock: () => evaluatedAt,
      );

      await cubit.restore('pattern-1');

      expect(port.operations, ['restore:pattern-1', 'detect']);
      expect(_patternsFrom(cubit.state).single.id, 'pattern-1');

      await cubit.close();
    },
  );
}

List<GentlePatternViewModel> _patternsFrom(GentlePatternsState state) =>
    state.when(
      initial: () => fail('Expected a completed local operation'),
      loading: (_) => fail('Expected a completed local operation'),
      loaded: (patterns) => patterns,
      error: (patterns) => patterns,
    );

GentlePattern _pattern({required String id}) => GentlePattern(
  id: id,
  sourceActionRecordIds: const ['internal-action-record-id'],
  firstObservedAt: DateTime.utc(2026, 3, 10),
  lastObservedAt: DateTime.utc(2026, 3, 15),
  observationKey: 'gentlePatternObservation',
);

class _RecordingHabitDetectionPort extends HabitDetectionPort {
  List<GentlePattern> patterns = [_pattern(id: 'pattern-1')];
  final List<String> operations = [];
  final List<DateTime> evaluationTimes = [];
  Set<String> hiddenIds = <String>{};
  bool failHide = false;

  @override
  Future<List<GentlePattern>> detectGentlePatterns({
    required DateTime evaluatedAt,
  }) async {
    operations.add('detect');
    evaluationTimes.add(evaluatedAt);
    return patterns;
  }

  @override
  Future<void> hidePattern(String patternId) async {
    operations.add('hide:$patternId');
    if (failHide) throw StateError('offline');
    patterns = <GentlePattern>[];
  }

  @override
  Future<void> restorePattern(String patternId) async {
    operations.add('restore:$patternId');
    patterns = [_pattern(id: patternId)];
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
  Future<void> removeActionsForReflection(String reflectionId) =>
      throw UnimplementedError();

  @override
  Future<Set<String>> loadHiddenPatternIds() async => hiddenIds;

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
