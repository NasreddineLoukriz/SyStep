import 'package:uuid/uuid.dart';
import '../../domain/ports/habit_detection_port.dart';
import '../../domain/ports/encrypted_storage_port.dart';
import '../../domain/entities/action.dart';
import '../../domain/entities/habit.dart';

/// LocalHabitDetection implements habit detection logic
class LocalHabitDetection implements HabitDetectionPort {
  final EncryptedStoragePort _vault;

  LocalHabitDetection({required EncryptedStoragePort vault}) : _vault = vault;

  @override
  Future<List<Habit>> detectHabits() async {
    final recentActions = await getActionsByDays(7);

    if (recentActions.isEmpty) {
      return [];
    }

    // Group by action name
    final actionGroups = <String, List<Action>>{};
    for (final action in recentActions) {
      actionGroups
          .putIfAbsent(action.description, () => [])
          .add(action);
    }

    // Identify habits (3+ in 7 days)
    final habits = <Habit>[];
    for (final entry in actionGroups.entries) {
      if (entry.value.length >= 3) {
        final sortedDates = entry.value.map((a) => a.timestamp).toList()
          ..sort();

        final habit = Habit(
          id: const Uuid().v4(),
          actionName: entry.key,
          occurrenceCount: entry.value.length,
          firstDetected: sortedDates.first,
          lastOccurrence: sortedDates.last,
          impact: entry.value.first.impact,
          occurrenceDates: sortedDates,
        );

        habits.add(habit);
      }
    }

    return habits;
  }

  @override
  Future<void> recordAction(Action action) async {
    await _vault.storeEncrypted('action_${action.id}', action);
  }

  @override
  Future<void> updateHabitStatistics() async {
    // Update existing habits with latest statistics
    try {
      final keys = await _vault.getAllKeys();
      final habitKeys = keys.where((k) => k.startsWith('habit_')).toList();

      for (final key in habitKeys) {
        final habitData = await _vault.retrieveDecrypted(key);
        if (habitData is Map<String, dynamic>) {
          final habit = Habit.fromJson(habitData);
          // Statistics are computed on-demand via frequencyPerDay getter
          await _vault.storeEncrypted(key, habit);
        }
      }
    } catch (e) {
      // Silent fail
    }
  }

  @override
  Future<void> removeStaleHabits() async {
    try {
      final keys = await _vault.getAllKeys();
      final habitKeys = keys.where((k) => k.startsWith('habit_')).toList();

      const staleThreshold = Duration(days: 14);

      for (final key in habitKeys) {
        final habitData = await _vault.retrieveDecrypted(key);
        if (habitData is Map<String, dynamic>) {
          final habit = Habit.fromJson(habitData);
          if (habit.isStale(staleThreshold)) {
            await _vault.delete(key);
          }
        }
      }
    } catch (e) {
      // Silent fail
    }
  }

  @override
  Future<List<Action>> getAllActions() async {
    try {
      final keys = await _vault.getAllKeys();
      final actionKeys = keys.where((k) => k.startsWith('action_')).toList();

      final actions = <Action>[];
      for (final key in actionKeys) {
        final actionData = await _vault.retrieveDecrypted(key);
        if (actionData is Map<String, dynamic>) {
          actions.add(Action.fromJson(actionData));
        }
      }
      return actions;
    } catch (e) {
      return [];
    }
  }

  @override
  Future<List<Action>> getActionsByDays(int days) async {
    final allActions = await getAllActions();
    final cutoff = DateTime.now().subtract(Duration(days: days));

    return allActions
        .where((action) => action.timestamp.isAfter(cutoff))
        .toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
  }
}
