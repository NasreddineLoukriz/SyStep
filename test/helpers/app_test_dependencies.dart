import 'package:systep/src/core/domain/ports/encrypted_storage_port.dart';
import 'package:systep/src/core/domain/ports/habit_detection_port.dart';
import 'package:systep/src/core/infrastructure/adapters/local_habit_detection.dart';
import 'package:systep/src/core/infrastructure/config/service_locator.dart';
import 'package:systep/src/features/dialogue/logic/session_recorder.dart';
import 'package:systep/src/features/habits/logic/cubit/action_review_cubit.dart';
import 'package:systep/src/features/habits/logic/cubit/gentle_patterns_cubit.dart';
import 'package:systep/src/features/privacy/logic/cubit/privacy_cubit.dart';
import 'package:systep/src/features/privacy/logic/cubit/reflection_deletion_cubit.dart';

/// Registers the port-backed feature dependencies that [MyApp] resolves in
/// widget tests without bootstrapping Hive or external adapters.
void registerAppFeatureDependencies({
  required EncryptedStoragePort encryptedStorage,
  required SessionRecorder recorder,
}) {
  final habitDetection = LocalHabitDetection(vault: encryptedStorage);
  final gentlePatterns = GentlePatternsCubit(habitDetection: habitDetection);

  getIt
    ..registerSingleton<HabitDetectionPort>(habitDetection)
    ..registerSingleton<GentlePatternsCubit>(gentlePatterns)
    ..registerSingleton<ActionReviewCubit>(
      ActionReviewCubit(habitDetection: habitDetection),
    )
    ..registerSingleton<PrivacyCubit>(
      PrivacyCubit(encryptedStorage: encryptedStorage),
    )
    ..registerSingleton<ReflectionDeletionCubit>(
      ReflectionDeletionCubit(
        recorder: recorder,
        habitDetection: () => habitDetection,
        refreshGentlePatterns: gentlePatterns.refresh,
      ),
    );
}
