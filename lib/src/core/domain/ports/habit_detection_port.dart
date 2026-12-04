import '../entities/action.dart';
import '../entities/habit.dart';

/// Abstract port for automatic habit detection
abstract class HabitDetectionPort {
  /// Detects habits from stored actions (3+ in 7 days)
  Future<List<Habit>> detectHabits();

  /// Records a new action
  Future<void> recordAction(Action action);

  /// Updates habit statistics
  Future<void> updateHabitStatistics();

  /// Removes habits inactive for 14+ days
  Future<void> removeStaleHabits();

  /// Gets all recorded actions
  Future<List<Action>> getAllActions();

  /// Gets actions from last N days
  Future<List<Action>> getActionsByDays(int days);
}
