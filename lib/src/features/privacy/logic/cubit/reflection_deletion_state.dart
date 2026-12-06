import 'package:systep/src/features/dialogue/logic/session_recorder.dart';

/// UI states for confirmed deletion of an encrypted reflection.
sealed class ReflectionDeletionState {
  const ReflectionDeletionState();
}

class ReflectionDeletionLoading extends ReflectionDeletionState {
  const ReflectionDeletionLoading();
}

class ReflectionDeletionReady extends ReflectionDeletionState {
  const ReflectionDeletionReady(this.session);

  final SessionSnapshot? session;
}

class ReflectionDeletionAwaitingConfirmation extends ReflectionDeletionState {
  const ReflectionDeletionAwaitingConfirmation(this.session);

  final SessionSnapshot session;
}

class ReflectionDeletionInProgress extends ReflectionDeletionState {
  const ReflectionDeletionInProgress(this.session);

  final SessionSnapshot session;
}

/// A successful deletion retains the accepted persisted ID for the following
/// provenance-removal step. Task 6.1 will consume [reflectionId].
class ReflectionDeletionSucceeded extends ReflectionDeletionState {
  const ReflectionDeletionSucceeded({
    required this.reflectionId,
    required this.nextSession,
  });

  final String reflectionId;
  final SessionSnapshot? nextSession;
}

class ReflectionDeletionFailed extends ReflectionDeletionState {
  const ReflectionDeletionFailed(this.session, {this.acceptedReflectionId});

  final SessionSnapshot session;

  /// Set only when encrypted session deletion succeeded but linked accepted
  /// actions could not yet be removed. Retrying resumes that cleanup without
  /// attempting to delete the already-removed session again.
  final String? acceptedReflectionId;
}
