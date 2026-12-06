import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:systep/src/core/domain/entities/extracted_action.dart';
import 'package:systep/src/core/domain/ports/habit_detection_port.dart';

part 'action_review_cubit.freezed.dart';
part 'action_review_state.dart';

/// Coordinates the local-only review of actions extracted from a reflection.
///
/// The cubit owns no storage dependency. It delegates extraction and
/// idempotent persistence to [HabitDetectionPort].
class ActionReviewCubit extends Cubit<ActionReviewState> {
  ActionReviewCubit({required HabitDetectionPort habitDetection})
    : _habitDetection = habitDetection,
      super(const ActionReviewState.idle());

  final HabitDetectionPort _habitDetection;

  _ReviewRequest? _latestRequest;
  _ConfirmationRequest? _retryConfirmation;
  bool _isConfirming = false;

  /// Extracts local review candidates after an encrypted reflection is stored.
  Future<void> beginReview({
    required String reflectionId,
    required String reflection,
    required DateTime reflectedAt,
  }) async {
    final request = _ReviewRequest(
      reflectionId: reflectionId,
      reflection: reflection,
      reflectedAt: reflectedAt,
    );
    _latestRequest = request;
    _retryConfirmation = null;

    emit(const ActionReviewState.extracting());

    try {
      final extracted = await _habitDetection.extractActions(
        reflection: reflection,
        reflectedAt: reflectedAt,
      );
      if (isClosed || _latestRequest != request) {
        return;
      }

      final actions = List<ExtractedAction>.unmodifiable(extracted);
      if (actions.isEmpty) {
        emit(const ActionReviewState.complete());
        return;
      }

      emit(
        ActionReviewState.reviewing(
          reflectionId: reflectionId,
          reflectedAt: reflectedAt,
          actions: actions,
        ),
      );
    } catch (_) {
      if (isClosed || _latestRequest != request) {
        return;
      }
      emit(const ActionReviewState.error());
    }
  }

  /// Persists only selected candidates from the immutable reviewing state.
  ///
  /// A second call while persistence is in flight is ignored. An empty
  /// selection completes review without calling the port.
  Future<void> confirm(Iterable<String> acceptedIds) async {
    if (_isConfirming || state is! _Reviewing) {
      return;
    }

    final reviewing = state as _Reviewing;
    final selectedActionIds = Set<String>.unmodifiable(acceptedIds.toSet());
    final accepted = List<ExtractedAction>.unmodifiable(
      reviewing.actions.where(
        (action) => selectedActionIds.contains(action.id),
      ),
    );
    final confirmation = _ConfirmationRequest(
      reflectionId: reviewing.reflectionId,
      reflectedAt: reviewing.reflectedAt,
      actions: List<ExtractedAction>.unmodifiable(reviewing.actions),
      selectedActionIds: selectedActionIds,
      accepted: accepted,
    );

    if (accepted.isEmpty) {
      _retryConfirmation = null;
      emit(const ActionReviewState.complete());
      return;
    }

    await _saveConfirmation(confirmation);
  }

  /// Retries the last failed extraction or confirmation without changing the
  /// selected action IDs.
  Future<void> retry() async {
    final confirmation = _retryConfirmation;
    if (confirmation != null) {
      await _saveConfirmation(confirmation);
      return;
    }

    final request = _latestRequest;
    if (request != null && state is _Error) {
      await beginReview(
        reflectionId: request.reflectionId,
        reflection: request.reflection,
        reflectedAt: request.reflectedAt,
      );
    }
  }

  Future<void> _saveConfirmation(_ConfirmationRequest confirmation) async {
    if (_isConfirming) {
      return;
    }

    _isConfirming = true;
    _retryConfirmation = confirmation;
    emit(const ActionReviewState.saving());

    try {
      await _habitDetection.saveAcceptedActions(
        reflectionId: confirmation.reflectionId,
        reflectedAt: confirmation.reflectedAt,
        accepted: confirmation.accepted,
      );
      if (!isClosed) {
        _retryConfirmation = null;
        emit(const ActionReviewState.complete());
      }
    } catch (_) {
      if (!isClosed) {
        emit(
          ActionReviewState.error(
            actions: confirmation.actions,
            selectedActionIds: confirmation.selectedActionIds,
          ),
        );
      }
    } finally {
      _isConfirming = false;
    }
  }
}

class _ReviewRequest {
  const _ReviewRequest({
    required this.reflectionId,
    required this.reflection,
    required this.reflectedAt,
  });

  final String reflectionId;
  final String reflection;
  final DateTime reflectedAt;
}

class _ConfirmationRequest {
  const _ConfirmationRequest({
    required this.reflectionId,
    required this.reflectedAt,
    required this.actions,
    required this.selectedActionIds,
    required this.accepted,
  });

  final String reflectionId;
  final DateTime reflectedAt;
  final List<ExtractedAction> actions;
  final Set<String> selectedActionIds;
  final List<ExtractedAction> accepted;
}
