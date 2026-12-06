import '../entities/action.dart';
import '../entities/extracted_action.dart';
import '../entities/gentle_pattern.dart';
import '../entities/habit.dart';

/// Feature boundary for local action review and gentle-pattern detection.
///
/// New feature code uses the versioned action and pattern methods below. The
/// legacy methods remain while their callers are migrated in later tasks.
abstract class HabitDetectionPort {
  /// Extracts review candidates from a reflection that remains on this device.
  ///
  /// The temporary default preserves the legacy adapter until task 2.1 replaces
  /// it with the local implementation.
  Future<List<ExtractedAction>> extractActions({
    required String reflection,
    required DateTime reflectedAt,
  }) => Future.error(
    UnsupportedError('Local action extraction has not been configured.'),
  );

  /// Persists only the candidates accepted during one reflection review.
  Future<void> saveAcceptedActions({
    required String reflectionId,
    required DateTime reflectedAt,
    required Iterable<ExtractedAction> accepted,
  }) => Future.error(
    UnsupportedError('Accepted-action storage has not been configured.'),
  );

  /// Returns displayable, non-hidden observations at [evaluatedAt].
  Future<List<GentlePattern>> detectGentlePatterns({
    required DateTime evaluatedAt,
  }) => Future.error(
    UnsupportedError('Gentle-pattern detection has not been configured.'),
  );

  /// Removes accepted-action provenance created from [reflectionId].
  Future<void> removeActionsForReflection(String reflectionId) => Future.error(
    UnsupportedError('Action-record removal has not been configured.'),
  );

  /// Hides a qualifying pattern without deleting its accepted actions.
  Future<void> hidePattern(String patternId) =>
      Future.error(UnsupportedError('Pattern hiding has not been configured.'));

  /// Restores a previously hidden pattern when it still qualifies.
  Future<void> restorePattern(String patternId) => Future.error(
    UnsupportedError('Pattern restoration has not been configured.'),
  );

  /// Loads local hidden-pattern IDs for a restore affordance.
  Future<Set<String>> loadHiddenPatternIds() => Future.error(
    UnsupportedError('Hidden-pattern state has not been configured.'),
  );

  /// Detects habits from stored actions (3+ in 7 days).
  ///
  /// Deprecated: use [detectGentlePatterns] after the feature migration.
  Future<List<Habit>> detectHabits();

  /// Records a new action.
  ///
  /// Deprecated: accepted actions are persisted through [saveAcceptedActions].
  Future<void> recordAction(Action action);

  /// Updates habit statistics.
  ///
  /// Deprecated: gentle patterns are evaluated from retained action records.
  Future<void> updateHabitStatistics();

  /// Removes habits inactive for 14+ days.
  ///
  /// Deprecated: gentle patterns are derived and are never stored as habits.
  Future<void> removeStaleHabits();

  /// Gets all recorded actions.
  ///
  /// Deprecated: provenance remains internal to the detection adapter.
  Future<List<Action>> getAllActions();

  /// Gets actions from last N days.
  ///
  /// Deprecated: use gentle-pattern evaluation rather than raw action reads.
  Future<List<Action>> getActionsByDays(int days);
}
