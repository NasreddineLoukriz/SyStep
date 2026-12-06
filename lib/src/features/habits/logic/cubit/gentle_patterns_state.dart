part of 'gentle_patterns_cubit.dart';

/// Presentation-safe details for one current gentle observation.
///
/// The view model deliberately omits action-record provenance, qualification
/// counts, and encrypted-storage details. The opaque ID is only used to request
/// a hide or restore operation through [GentlePatternsCubit].
class GentlePatternViewModel {
  const GentlePatternViewModel({
    required this.id,
    required this.observationKey,
  });

  final String id;
  final String observationKey;
}

@freezed
sealed class GentlePatternsState with _$GentlePatternsState {
  const factory GentlePatternsState.initial() = _Initial;

  /// A load or refresh is underway. Existing observations remain available so
  /// a transient refresh does not replace the calm current view with a blank.
  const factory GentlePatternsState.loading({
    @Default(<GentlePatternViewModel>[]) List<GentlePatternViewModel> patterns,
  }) = _Loading;

  /// The detector's current eligible, non-hidden observations.
  const factory GentlePatternsState.loaded({
    required List<GentlePatternViewModel> patterns,
  }) = _Loaded;

  /// A recoverable local operation failure. Presentation supplies calm,
  /// localized retry copy rather than exposing an adapter error.
  const factory GentlePatternsState.error({
    @Default(<GentlePatternViewModel>[]) List<GentlePatternViewModel> patterns,
  }) = _Error;
}
