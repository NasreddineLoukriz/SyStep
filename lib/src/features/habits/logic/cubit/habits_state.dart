part of 'habits_cubit.dart';

@freezed
class HabitsState with _$HabitsState {
  const factory HabitsState.initial() = _Initial;
  const factory HabitsState.loading() = _Loading;
  const factory HabitsState.loaded(List<HabitEntity> habits) = _Loaded;
  const factory HabitsState.habitAdded(HabitEntity habit) = _HabitAdded;
  const factory HabitsState.error(String message) = _Error;
}
