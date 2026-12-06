part of 'action_review_cubit.dart';

@freezed
class ActionReviewState with _$ActionReviewState {
  const factory ActionReviewState.idle() = _Idle;

  const factory ActionReviewState.extracting() = _Extracting;

  const factory ActionReviewState.reviewing({
    required String reflectionId,
    required DateTime reflectedAt,
    required List<ExtractedAction> actions,
  }) = _Reviewing;

  const factory ActionReviewState.saving() = _Saving;

  const factory ActionReviewState.complete() = _Complete;

  /// A recoverable extraction or confirmation failure.
  ///
  /// Confirmation failures retain the review candidates and chosen IDs so the
  /// sheet can restore the person's choices before retrying.
  const factory ActionReviewState.error({
    @Default(<ExtractedAction>[]) List<ExtractedAction> actions,
    @Default(<String>{}) Set<String> selectedActionIds,
  }) = _Error;
}
