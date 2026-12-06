import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:systep/src/core/domain/entities/gentle_pattern.dart';
import 'package:systep/src/core/domain/ports/habit_detection_port.dart';

part 'gentle_patterns_cubit.freezed.dart';
part 'gentle_patterns_state.dart';

/// Loads the current local gentle observations and coordinates hiding them.
///
/// The cubit only knows [HabitDetectionPort]. It never receives encrypted
/// storage, storage keys, or qualification counts, keeping those details out
/// of feature state and presentation.
class GentlePatternsCubit extends Cubit<GentlePatternsState> {
  GentlePatternsCubit({
    required HabitDetectionPort habitDetection,
    DateTime Function()? clock,
  }) : _habitDetection = habitDetection,
       _clock = clock ?? DateTime.now,
       super(const GentlePatternsState.initial());

  final HabitDetectionPort _habitDetection;
  final DateTime Function() _clock;

  List<GentlePatternViewModel> _patterns = const <GentlePatternViewModel>[];
  _RetryOperation? _retryOperation;
  int _operationVersion = 0;
  bool _isMutating = false;

  /// Loads the detector's displayable observations for the first entry.
  Future<void> loadPatterns() => _loadPatterns();

  /// Reevaluates the current local observations without exposing detector
  /// details to the caller.
  Future<void> refresh() => _loadPatterns();

  /// Persists a local hidden state, then reloads the display projection.
  Future<void> hide(String patternId) =>
      _changeVisibility(patternId, _VisibilityChange.hide);

  /// Removes local hidden state, then reloads the display projection.
  Future<void> restore(String patternId) =>
      _changeVisibility(patternId, _VisibilityChange.restore);

  /// Lists locally hidden observations for a restore-only presentation.
  ///
  /// Hidden IDs remain opaque. The presentation receives no storage details,
  /// source-action records, or qualification counts, and resolves the approved
  /// observation copy from the returned key.
  Future<List<GentlePatternViewModel>> loadHiddenObservations() async {
    try {
      final hiddenIds = await _habitDetection.loadHiddenPatternIds();
      return List<GentlePatternViewModel>.unmodifiable(
        hiddenIds.map(
          (id) => GentlePatternViewModel(
            id: id,
            observationKey: 'gentlePatternObservation',
          ),
        ),
      );
    } catch (_) {
      if (!isClosed) {
        _retryOperation = const _RetryOperation.load();
        emit(GentlePatternsState.error(patterns: _patterns));
      }
      return const <GentlePatternViewModel>[];
    }
  }

  /// Repeats the failed local load, hide, or restore action.
  Future<void> retry() async {
    final retryOperation = _retryOperation;
    if (retryOperation == null) {
      await refresh();
      return;
    }

    switch (retryOperation.change) {
      case null:
        await refresh();
      case _VisibilityChange.hide:
        await hide(retryOperation.patternId!);
      case _VisibilityChange.restore:
        await restore(retryOperation.patternId!);
    }
  }

  Future<void> _loadPatterns() async {
    final operationVersion = ++_operationVersion;
    emit(GentlePatternsState.loading(patterns: _patterns));

    try {
      final patterns = await _habitDetection.detectGentlePatterns(
        evaluatedAt: _clock(),
      );
      if (isClosed || operationVersion != _operationVersion) {
        return;
      }

      _patterns = List<GentlePatternViewModel>.unmodifiable(
        patterns.map(_toViewModel),
      );
      _retryOperation = null;
      emit(GentlePatternsState.loaded(patterns: _patterns));
    } catch (_) {
      if (isClosed || operationVersion != _operationVersion) {
        return;
      }

      _retryOperation = const _RetryOperation.load();
      emit(GentlePatternsState.error(patterns: _patterns));
    }
  }

  Future<void> _changeVisibility(
    String patternId,
    _VisibilityChange change,
  ) async {
    final opaquePatternId = patternId.trim();
    if (opaquePatternId.isEmpty || _isMutating) {
      return;
    }

    _isMutating = true;
    final operationVersion = ++_operationVersion;
    try {
      switch (change) {
        case _VisibilityChange.hide:
          await _habitDetection.hidePattern(opaquePatternId);
        case _VisibilityChange.restore:
          await _habitDetection.restorePattern(opaquePatternId);
      }
      if (isClosed || operationVersion != _operationVersion) {
        return;
      }

      await _loadPatterns();
    } catch (_) {
      if (!isClosed && operationVersion == _operationVersion) {
        _retryOperation = _RetryOperation.change(change, opaquePatternId);
        emit(GentlePatternsState.error(patterns: _patterns));
      }
    } finally {
      _isMutating = false;
    }
  }

  static GentlePatternViewModel _toViewModel(GentlePattern pattern) =>
      GentlePatternViewModel(
        id: pattern.id,
        observationKey: pattern.observationKey,
      );
}

enum _VisibilityChange { hide, restore }

class _RetryOperation {
  const _RetryOperation.load() : change = null, patternId = null;

  const _RetryOperation.change(this.change, this.patternId);

  final _VisibilityChange? change;
  final String? patternId;
}
