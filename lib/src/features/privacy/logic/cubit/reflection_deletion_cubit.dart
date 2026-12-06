import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:systep/src/core/domain/ports/habit_detection_port.dart';
import 'package:systep/src/features/dialogue/logic/session_recorder.dart';
import 'package:systep/src/features/privacy/logic/cubit/reflection_deletion_state.dart';

/// Coordinates deletion of a persisted encrypted reflection.
///
/// The Cubit owns the confirmation state. It only invokes [SessionRecorder]'s
/// encrypted-session boundary after the person has explicitly confirmed.
/// Action provenance stays behind [HabitDetectionPort], and the projection
/// refresh callback keeps this feature independent of habits feature logic.
class ReflectionDeletionCubit extends Cubit<ReflectionDeletionState> {
  ReflectionDeletionCubit({
    required SessionRecorder recorder,
    required HabitDetectionPort Function() habitDetection,
    required Future<void> Function() refreshGentlePatterns,
  }) : _recorder = recorder,
       _habitDetection = habitDetection,
       _refreshGentlePatterns = refreshGentlePatterns,
       super(const ReflectionDeletionLoading());

  final SessionRecorder _recorder;
  final HabitDetectionPort Function() _habitDetection;
  final Future<void> Function() _refreshGentlePatterns;
  bool _isDeleting = false;

  /// Loads the persisted reflection that the originating privacy flow shows.
  Future<void> load() async {
    emit(const ReflectionDeletionLoading());
    final session = _recorder.latest.value ?? await _recorder.loadLatest();
    if (!isClosed) {
      emit(ReflectionDeletionReady(session));
    }
  }

  /// Requests confirmation for the currently displayed persisted reflection.
  /// This command does not delete anything.
  void requestConfirmation() {
    final session = switch (state) {
      ReflectionDeletionReady(:final session) => session,
      ReflectionDeletionFailed(:final session) => session,
      _ => null,
    };
    if (session != null) {
      emit(ReflectionDeletionAwaitingConfirmation(session));
    }
  }

  /// Keeps the persisted reflection when the confirmation is dismissed.
  void cancelConfirmation() {
    final session = switch (state) {
      ReflectionDeletionAwaitingConfirmation(:final session) => session,
      _ => null,
    };
    if (session != null) {
      emit(ReflectionDeletionReady(session));
    }
  }

  /// Deletes the reflection only from the explicit confirmation state.
  Future<void> confirmDeletion() async {
    if (_isDeleting || state is! ReflectionDeletionAwaitingConfirmation) {
      return;
    }

    final session = (state as ReflectionDeletionAwaitingConfirmation).session;
    await _delete(session);
  }

  /// Retries only the operation that remains after the accepted deletion.
  Future<void> retry() async {
    if (_isDeleting || state is! ReflectionDeletionFailed) return;

    final failedState = state as ReflectionDeletionFailed;
    final acceptedReflectionId = failedState.acceptedReflectionId;
    if (acceptedReflectionId != null) {
      await _removeActionProvenance(failedState.session, acceptedReflectionId);
      return;
    }

    await _delete(failedState.session);
  }

  Future<void> _delete(SessionSnapshot session) async {
    _isDeleting = true;
    emit(ReflectionDeletionInProgress(session));
    try {
      final acceptedReflectionId = await _recorder.deletePersistedSession(
        session.id,
      );
      await _removeActionProvenance(session, acceptedReflectionId);
    } catch (_) {
      if (!isClosed) emit(ReflectionDeletionFailed(session));
    } finally {
      _isDeleting = false;
    }
  }

  Future<void> _removeActionProvenance(
    SessionSnapshot session,
    String acceptedReflectionId,
  ) async {
    _isDeleting = true;
    emit(ReflectionDeletionInProgress(session));
    try {
      await _habitDetection().removeActionsForReflection(acceptedReflectionId);
      await _refreshGentlePatterns();
      final nextSession = await _recorder.loadLatest();
      if (!isClosed) {
        emit(
          ReflectionDeletionSucceeded(
            reflectionId: acceptedReflectionId,
            nextSession: nextSession,
          ),
        );
      }
    } catch (_) {
      if (!isClosed) {
        emit(
          ReflectionDeletionFailed(
            session,
            acceptedReflectionId: acceptedReflectionId,
          ),
        );
      }
    } finally {
      _isDeleting = false;
    }
  }
}
