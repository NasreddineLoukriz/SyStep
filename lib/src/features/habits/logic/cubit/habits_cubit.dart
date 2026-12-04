import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:systep/src/core/domain/entities/habit_entity.dart';
import 'package:systep/src/core/domain/exceptions/sysstep_exception.dart';
import 'package:systep/src/core/domain/ports/encrypted_storage_port.dart';

part 'habits_cubit.freezed.dart';
part 'habits_state.dart';

class HabitsCubit extends Cubit<HabitsState> {
  HabitsCubit({required EncryptedStoragePort encryptedStorage})
      : _encryptedStorage = encryptedStorage,
        super(const HabitsState.initial());

  final EncryptedStoragePort _encryptedStorage;

  /// Load all detected habits
  Future<void> loadHabits() async {
    try {
      emit(const HabitsState.loading());
      
      final habitsData = await _encryptedStorage.retrieveDecrypted('habits');
      if (habitsData == null || habitsData is! Map<String, dynamic>) {
        emit(const HabitsState.loaded([]));
        return;
      }

      final habitsList = <HabitEntity>[];
      
      emit(HabitsState.loaded(habitsList));
    } on VaultException catch (e) {
      emit(HabitsState.error('Storage error: ${e.message}'));
    } catch (e) {
      emit(HabitsState.error(e.toString()));
    }
  }

  /// Add detected habit
  Future<void> addHabit(HabitEntity habit) async {
    try {
      // Persistence is intentionally left to the habit-detection flow.
      // The current UI still displays sample habits, so reload the stored
      // collection without creating an unused local copy.
      await loadHabits();
    } catch (e) {
      emit(HabitsState.error(e.toString()));
    }
  }
}
