// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'action_review_cubit.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

/// @nodoc
mixin _$ActionReviewState {
  @optionalTypeArgs
  TResult when<TResult extends Object?>({
    required TResult Function() idle,
    required TResult Function() extracting,
    required TResult Function(String reflectionId, DateTime reflectedAt,
            List<ExtractedAction> actions)
        reviewing,
    required TResult Function() saving,
    required TResult Function() complete,
    required TResult Function(
            List<ExtractedAction> actions, Set<String> selectedActionIds)
        error,
  }) =>
      throw _privateConstructorUsedError;
  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>({
    TResult? Function()? idle,
    TResult? Function()? extracting,
    TResult? Function(String reflectionId, DateTime reflectedAt,
            List<ExtractedAction> actions)?
        reviewing,
    TResult? Function()? saving,
    TResult? Function()? complete,
    TResult? Function(
            List<ExtractedAction> actions, Set<String> selectedActionIds)?
        error,
  }) =>
      throw _privateConstructorUsedError;
  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>({
    TResult Function()? idle,
    TResult Function()? extracting,
    TResult Function(String reflectionId, DateTime reflectedAt,
            List<ExtractedAction> actions)?
        reviewing,
    TResult Function()? saving,
    TResult Function()? complete,
    TResult Function(
            List<ExtractedAction> actions, Set<String> selectedActionIds)?
        error,
    required TResult orElse(),
  }) =>
      throw _privateConstructorUsedError;
  @optionalTypeArgs
  TResult map<TResult extends Object?>({
    required TResult Function(_Idle value) idle,
    required TResult Function(_Extracting value) extracting,
    required TResult Function(_Reviewing value) reviewing,
    required TResult Function(_Saving value) saving,
    required TResult Function(_Complete value) complete,
    required TResult Function(_Error value) error,
  }) =>
      throw _privateConstructorUsedError;
  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>({
    TResult? Function(_Idle value)? idle,
    TResult? Function(_Extracting value)? extracting,
    TResult? Function(_Reviewing value)? reviewing,
    TResult? Function(_Saving value)? saving,
    TResult? Function(_Complete value)? complete,
    TResult? Function(_Error value)? error,
  }) =>
      throw _privateConstructorUsedError;
  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>({
    TResult Function(_Idle value)? idle,
    TResult Function(_Extracting value)? extracting,
    TResult Function(_Reviewing value)? reviewing,
    TResult Function(_Saving value)? saving,
    TResult Function(_Complete value)? complete,
    TResult Function(_Error value)? error,
    required TResult orElse(),
  }) =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ActionReviewStateCopyWith<$Res> {
  factory $ActionReviewStateCopyWith(
          ActionReviewState value, $Res Function(ActionReviewState) then) =
      _$ActionReviewStateCopyWithImpl<$Res, ActionReviewState>;
}

/// @nodoc
class _$ActionReviewStateCopyWithImpl<$Res, $Val extends ActionReviewState>
    implements $ActionReviewStateCopyWith<$Res> {
  _$ActionReviewStateCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;
}

/// @nodoc
abstract class _$$IdleImplCopyWith<$Res> {
  factory _$$IdleImplCopyWith(
          _$IdleImpl value, $Res Function(_$IdleImpl) then) =
      __$$IdleImplCopyWithImpl<$Res>;
}

/// @nodoc
class __$$IdleImplCopyWithImpl<$Res>
    extends _$ActionReviewStateCopyWithImpl<$Res, _$IdleImpl>
    implements _$$IdleImplCopyWith<$Res> {
  __$$IdleImplCopyWithImpl(_$IdleImpl _value, $Res Function(_$IdleImpl) _then)
      : super(_value, _then);
}

/// @nodoc

class _$IdleImpl implements _Idle {
  const _$IdleImpl();

  @override
  String toString() {
    return 'ActionReviewState.idle()';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is _$IdleImpl);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  @optionalTypeArgs
  TResult when<TResult extends Object?>({
    required TResult Function() idle,
    required TResult Function() extracting,
    required TResult Function(String reflectionId, DateTime reflectedAt,
            List<ExtractedAction> actions)
        reviewing,
    required TResult Function() saving,
    required TResult Function() complete,
    required TResult Function(
            List<ExtractedAction> actions, Set<String> selectedActionIds)
        error,
  }) {
    return idle();
  }

  @override
  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>({
    TResult? Function()? idle,
    TResult? Function()? extracting,
    TResult? Function(String reflectionId, DateTime reflectedAt,
            List<ExtractedAction> actions)?
        reviewing,
    TResult? Function()? saving,
    TResult? Function()? complete,
    TResult? Function(
            List<ExtractedAction> actions, Set<String> selectedActionIds)?
        error,
  }) {
    return idle?.call();
  }

  @override
  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>({
    TResult Function()? idle,
    TResult Function()? extracting,
    TResult Function(String reflectionId, DateTime reflectedAt,
            List<ExtractedAction> actions)?
        reviewing,
    TResult Function()? saving,
    TResult Function()? complete,
    TResult Function(
            List<ExtractedAction> actions, Set<String> selectedActionIds)?
        error,
    required TResult orElse(),
  }) {
    if (idle != null) {
      return idle();
    }
    return orElse();
  }

  @override
  @optionalTypeArgs
  TResult map<TResult extends Object?>({
    required TResult Function(_Idle value) idle,
    required TResult Function(_Extracting value) extracting,
    required TResult Function(_Reviewing value) reviewing,
    required TResult Function(_Saving value) saving,
    required TResult Function(_Complete value) complete,
    required TResult Function(_Error value) error,
  }) {
    return idle(this);
  }

  @override
  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>({
    TResult? Function(_Idle value)? idle,
    TResult? Function(_Extracting value)? extracting,
    TResult? Function(_Reviewing value)? reviewing,
    TResult? Function(_Saving value)? saving,
    TResult? Function(_Complete value)? complete,
    TResult? Function(_Error value)? error,
  }) {
    return idle?.call(this);
  }

  @override
  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>({
    TResult Function(_Idle value)? idle,
    TResult Function(_Extracting value)? extracting,
    TResult Function(_Reviewing value)? reviewing,
    TResult Function(_Saving value)? saving,
    TResult Function(_Complete value)? complete,
    TResult Function(_Error value)? error,
    required TResult orElse(),
  }) {
    if (idle != null) {
      return idle(this);
    }
    return orElse();
  }
}

abstract class _Idle implements ActionReviewState {
  const factory _Idle() = _$IdleImpl;
}

/// @nodoc
abstract class _$$ExtractingImplCopyWith<$Res> {
  factory _$$ExtractingImplCopyWith(
          _$ExtractingImpl value, $Res Function(_$ExtractingImpl) then) =
      __$$ExtractingImplCopyWithImpl<$Res>;
}

/// @nodoc
class __$$ExtractingImplCopyWithImpl<$Res>
    extends _$ActionReviewStateCopyWithImpl<$Res, _$ExtractingImpl>
    implements _$$ExtractingImplCopyWith<$Res> {
  __$$ExtractingImplCopyWithImpl(
      _$ExtractingImpl _value, $Res Function(_$ExtractingImpl) _then)
      : super(_value, _then);
}

/// @nodoc

class _$ExtractingImpl implements _Extracting {
  const _$ExtractingImpl();

  @override
  String toString() {
    return 'ActionReviewState.extracting()';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is _$ExtractingImpl);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  @optionalTypeArgs
  TResult when<TResult extends Object?>({
    required TResult Function() idle,
    required TResult Function() extracting,
    required TResult Function(String reflectionId, DateTime reflectedAt,
            List<ExtractedAction> actions)
        reviewing,
    required TResult Function() saving,
    required TResult Function() complete,
    required TResult Function(
            List<ExtractedAction> actions, Set<String> selectedActionIds)
        error,
  }) {
    return extracting();
  }

  @override
  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>({
    TResult? Function()? idle,
    TResult? Function()? extracting,
    TResult? Function(String reflectionId, DateTime reflectedAt,
            List<ExtractedAction> actions)?
        reviewing,
    TResult? Function()? saving,
    TResult? Function()? complete,
    TResult? Function(
            List<ExtractedAction> actions, Set<String> selectedActionIds)?
        error,
  }) {
    return extracting?.call();
  }

  @override
  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>({
    TResult Function()? idle,
    TResult Function()? extracting,
    TResult Function(String reflectionId, DateTime reflectedAt,
            List<ExtractedAction> actions)?
        reviewing,
    TResult Function()? saving,
    TResult Function()? complete,
    TResult Function(
            List<ExtractedAction> actions, Set<String> selectedActionIds)?
        error,
    required TResult orElse(),
  }) {
    if (extracting != null) {
      return extracting();
    }
    return orElse();
  }

  @override
  @optionalTypeArgs
  TResult map<TResult extends Object?>({
    required TResult Function(_Idle value) idle,
    required TResult Function(_Extracting value) extracting,
    required TResult Function(_Reviewing value) reviewing,
    required TResult Function(_Saving value) saving,
    required TResult Function(_Complete value) complete,
    required TResult Function(_Error value) error,
  }) {
    return extracting(this);
  }

  @override
  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>({
    TResult? Function(_Idle value)? idle,
    TResult? Function(_Extracting value)? extracting,
    TResult? Function(_Reviewing value)? reviewing,
    TResult? Function(_Saving value)? saving,
    TResult? Function(_Complete value)? complete,
    TResult? Function(_Error value)? error,
  }) {
    return extracting?.call(this);
  }

  @override
  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>({
    TResult Function(_Idle value)? idle,
    TResult Function(_Extracting value)? extracting,
    TResult Function(_Reviewing value)? reviewing,
    TResult Function(_Saving value)? saving,
    TResult Function(_Complete value)? complete,
    TResult Function(_Error value)? error,
    required TResult orElse(),
  }) {
    if (extracting != null) {
      return extracting(this);
    }
    return orElse();
  }
}

abstract class _Extracting implements ActionReviewState {
  const factory _Extracting() = _$ExtractingImpl;
}

/// @nodoc
abstract class _$$ReviewingImplCopyWith<$Res> {
  factory _$$ReviewingImplCopyWith(
          _$ReviewingImpl value, $Res Function(_$ReviewingImpl) then) =
      __$$ReviewingImplCopyWithImpl<$Res>;
  @useResult
  $Res call(
      {String reflectionId,
      DateTime reflectedAt,
      List<ExtractedAction> actions});
}

/// @nodoc
class __$$ReviewingImplCopyWithImpl<$Res>
    extends _$ActionReviewStateCopyWithImpl<$Res, _$ReviewingImpl>
    implements _$$ReviewingImplCopyWith<$Res> {
  __$$ReviewingImplCopyWithImpl(
      _$ReviewingImpl _value, $Res Function(_$ReviewingImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? reflectionId = null,
    Object? reflectedAt = null,
    Object? actions = null,
  }) {
    return _then(_$ReviewingImpl(
      reflectionId: null == reflectionId
          ? _value.reflectionId
          : reflectionId // ignore: cast_nullable_to_non_nullable
              as String,
      reflectedAt: null == reflectedAt
          ? _value.reflectedAt
          : reflectedAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
      actions: null == actions
          ? _value._actions
          : actions // ignore: cast_nullable_to_non_nullable
              as List<ExtractedAction>,
    ));
  }
}

/// @nodoc

class _$ReviewingImpl implements _Reviewing {
  const _$ReviewingImpl(
      {required this.reflectionId,
      required this.reflectedAt,
      required final List<ExtractedAction> actions})
      : _actions = actions;

  @override
  final String reflectionId;
  @override
  final DateTime reflectedAt;
  final List<ExtractedAction> _actions;
  @override
  List<ExtractedAction> get actions {
    if (_actions is EqualUnmodifiableListView) return _actions;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_actions);
  }

  @override
  String toString() {
    return 'ActionReviewState.reviewing(reflectionId: $reflectionId, reflectedAt: $reflectedAt, actions: $actions)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ReviewingImpl &&
            (identical(other.reflectionId, reflectionId) ||
                other.reflectionId == reflectionId) &&
            (identical(other.reflectedAt, reflectedAt) ||
                other.reflectedAt == reflectedAt) &&
            const DeepCollectionEquality().equals(other._actions, _actions));
  }

  @override
  int get hashCode => Object.hash(runtimeType, reflectionId, reflectedAt,
      const DeepCollectionEquality().hash(_actions));

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$ReviewingImplCopyWith<_$ReviewingImpl> get copyWith =>
      __$$ReviewingImplCopyWithImpl<_$ReviewingImpl>(this, _$identity);

  @override
  @optionalTypeArgs
  TResult when<TResult extends Object?>({
    required TResult Function() idle,
    required TResult Function() extracting,
    required TResult Function(String reflectionId, DateTime reflectedAt,
            List<ExtractedAction> actions)
        reviewing,
    required TResult Function() saving,
    required TResult Function() complete,
    required TResult Function(
            List<ExtractedAction> actions, Set<String> selectedActionIds)
        error,
  }) {
    return reviewing(reflectionId, reflectedAt, actions);
  }

  @override
  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>({
    TResult? Function()? idle,
    TResult? Function()? extracting,
    TResult? Function(String reflectionId, DateTime reflectedAt,
            List<ExtractedAction> actions)?
        reviewing,
    TResult? Function()? saving,
    TResult? Function()? complete,
    TResult? Function(
            List<ExtractedAction> actions, Set<String> selectedActionIds)?
        error,
  }) {
    return reviewing?.call(reflectionId, reflectedAt, actions);
  }

  @override
  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>({
    TResult Function()? idle,
    TResult Function()? extracting,
    TResult Function(String reflectionId, DateTime reflectedAt,
            List<ExtractedAction> actions)?
        reviewing,
    TResult Function()? saving,
    TResult Function()? complete,
    TResult Function(
            List<ExtractedAction> actions, Set<String> selectedActionIds)?
        error,
    required TResult orElse(),
  }) {
    if (reviewing != null) {
      return reviewing(reflectionId, reflectedAt, actions);
    }
    return orElse();
  }

  @override
  @optionalTypeArgs
  TResult map<TResult extends Object?>({
    required TResult Function(_Idle value) idle,
    required TResult Function(_Extracting value) extracting,
    required TResult Function(_Reviewing value) reviewing,
    required TResult Function(_Saving value) saving,
    required TResult Function(_Complete value) complete,
    required TResult Function(_Error value) error,
  }) {
    return reviewing(this);
  }

  @override
  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>({
    TResult? Function(_Idle value)? idle,
    TResult? Function(_Extracting value)? extracting,
    TResult? Function(_Reviewing value)? reviewing,
    TResult? Function(_Saving value)? saving,
    TResult? Function(_Complete value)? complete,
    TResult? Function(_Error value)? error,
  }) {
    return reviewing?.call(this);
  }

  @override
  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>({
    TResult Function(_Idle value)? idle,
    TResult Function(_Extracting value)? extracting,
    TResult Function(_Reviewing value)? reviewing,
    TResult Function(_Saving value)? saving,
    TResult Function(_Complete value)? complete,
    TResult Function(_Error value)? error,
    required TResult orElse(),
  }) {
    if (reviewing != null) {
      return reviewing(this);
    }
    return orElse();
  }
}

abstract class _Reviewing implements ActionReviewState {
  const factory _Reviewing(
      {required final String reflectionId,
      required final DateTime reflectedAt,
      required final List<ExtractedAction> actions}) = _$ReviewingImpl;

  String get reflectionId;
  DateTime get reflectedAt;
  List<ExtractedAction> get actions;
  @JsonKey(ignore: true)
  _$$ReviewingImplCopyWith<_$ReviewingImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class _$$SavingImplCopyWith<$Res> {
  factory _$$SavingImplCopyWith(
          _$SavingImpl value, $Res Function(_$SavingImpl) then) =
      __$$SavingImplCopyWithImpl<$Res>;
}

/// @nodoc
class __$$SavingImplCopyWithImpl<$Res>
    extends _$ActionReviewStateCopyWithImpl<$Res, _$SavingImpl>
    implements _$$SavingImplCopyWith<$Res> {
  __$$SavingImplCopyWithImpl(
      _$SavingImpl _value, $Res Function(_$SavingImpl) _then)
      : super(_value, _then);
}

/// @nodoc

class _$SavingImpl implements _Saving {
  const _$SavingImpl();

  @override
  String toString() {
    return 'ActionReviewState.saving()';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is _$SavingImpl);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  @optionalTypeArgs
  TResult when<TResult extends Object?>({
    required TResult Function() idle,
    required TResult Function() extracting,
    required TResult Function(String reflectionId, DateTime reflectedAt,
            List<ExtractedAction> actions)
        reviewing,
    required TResult Function() saving,
    required TResult Function() complete,
    required TResult Function(
            List<ExtractedAction> actions, Set<String> selectedActionIds)
        error,
  }) {
    return saving();
  }

  @override
  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>({
    TResult? Function()? idle,
    TResult? Function()? extracting,
    TResult? Function(String reflectionId, DateTime reflectedAt,
            List<ExtractedAction> actions)?
        reviewing,
    TResult? Function()? saving,
    TResult? Function()? complete,
    TResult? Function(
            List<ExtractedAction> actions, Set<String> selectedActionIds)?
        error,
  }) {
    return saving?.call();
  }

  @override
  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>({
    TResult Function()? idle,
    TResult Function()? extracting,
    TResult Function(String reflectionId, DateTime reflectedAt,
            List<ExtractedAction> actions)?
        reviewing,
    TResult Function()? saving,
    TResult Function()? complete,
    TResult Function(
            List<ExtractedAction> actions, Set<String> selectedActionIds)?
        error,
    required TResult orElse(),
  }) {
    if (saving != null) {
      return saving();
    }
    return orElse();
  }

  @override
  @optionalTypeArgs
  TResult map<TResult extends Object?>({
    required TResult Function(_Idle value) idle,
    required TResult Function(_Extracting value) extracting,
    required TResult Function(_Reviewing value) reviewing,
    required TResult Function(_Saving value) saving,
    required TResult Function(_Complete value) complete,
    required TResult Function(_Error value) error,
  }) {
    return saving(this);
  }

  @override
  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>({
    TResult? Function(_Idle value)? idle,
    TResult? Function(_Extracting value)? extracting,
    TResult? Function(_Reviewing value)? reviewing,
    TResult? Function(_Saving value)? saving,
    TResult? Function(_Complete value)? complete,
    TResult? Function(_Error value)? error,
  }) {
    return saving?.call(this);
  }

  @override
  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>({
    TResult Function(_Idle value)? idle,
    TResult Function(_Extracting value)? extracting,
    TResult Function(_Reviewing value)? reviewing,
    TResult Function(_Saving value)? saving,
    TResult Function(_Complete value)? complete,
    TResult Function(_Error value)? error,
    required TResult orElse(),
  }) {
    if (saving != null) {
      return saving(this);
    }
    return orElse();
  }
}

abstract class _Saving implements ActionReviewState {
  const factory _Saving() = _$SavingImpl;
}

/// @nodoc
abstract class _$$CompleteImplCopyWith<$Res> {
  factory _$$CompleteImplCopyWith(
          _$CompleteImpl value, $Res Function(_$CompleteImpl) then) =
      __$$CompleteImplCopyWithImpl<$Res>;
}

/// @nodoc
class __$$CompleteImplCopyWithImpl<$Res>
    extends _$ActionReviewStateCopyWithImpl<$Res, _$CompleteImpl>
    implements _$$CompleteImplCopyWith<$Res> {
  __$$CompleteImplCopyWithImpl(
      _$CompleteImpl _value, $Res Function(_$CompleteImpl) _then)
      : super(_value, _then);
}

/// @nodoc

class _$CompleteImpl implements _Complete {
  const _$CompleteImpl();

  @override
  String toString() {
    return 'ActionReviewState.complete()';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is _$CompleteImpl);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  @optionalTypeArgs
  TResult when<TResult extends Object?>({
    required TResult Function() idle,
    required TResult Function() extracting,
    required TResult Function(String reflectionId, DateTime reflectedAt,
            List<ExtractedAction> actions)
        reviewing,
    required TResult Function() saving,
    required TResult Function() complete,
    required TResult Function(
            List<ExtractedAction> actions, Set<String> selectedActionIds)
        error,
  }) {
    return complete();
  }

  @override
  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>({
    TResult? Function()? idle,
    TResult? Function()? extracting,
    TResult? Function(String reflectionId, DateTime reflectedAt,
            List<ExtractedAction> actions)?
        reviewing,
    TResult? Function()? saving,
    TResult? Function()? complete,
    TResult? Function(
            List<ExtractedAction> actions, Set<String> selectedActionIds)?
        error,
  }) {
    return complete?.call();
  }

  @override
  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>({
    TResult Function()? idle,
    TResult Function()? extracting,
    TResult Function(String reflectionId, DateTime reflectedAt,
            List<ExtractedAction> actions)?
        reviewing,
    TResult Function()? saving,
    TResult Function()? complete,
    TResult Function(
            List<ExtractedAction> actions, Set<String> selectedActionIds)?
        error,
    required TResult orElse(),
  }) {
    if (complete != null) {
      return complete();
    }
    return orElse();
  }

  @override
  @optionalTypeArgs
  TResult map<TResult extends Object?>({
    required TResult Function(_Idle value) idle,
    required TResult Function(_Extracting value) extracting,
    required TResult Function(_Reviewing value) reviewing,
    required TResult Function(_Saving value) saving,
    required TResult Function(_Complete value) complete,
    required TResult Function(_Error value) error,
  }) {
    return complete(this);
  }

  @override
  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>({
    TResult? Function(_Idle value)? idle,
    TResult? Function(_Extracting value)? extracting,
    TResult? Function(_Reviewing value)? reviewing,
    TResult? Function(_Saving value)? saving,
    TResult? Function(_Complete value)? complete,
    TResult? Function(_Error value)? error,
  }) {
    return complete?.call(this);
  }

  @override
  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>({
    TResult Function(_Idle value)? idle,
    TResult Function(_Extracting value)? extracting,
    TResult Function(_Reviewing value)? reviewing,
    TResult Function(_Saving value)? saving,
    TResult Function(_Complete value)? complete,
    TResult Function(_Error value)? error,
    required TResult orElse(),
  }) {
    if (complete != null) {
      return complete(this);
    }
    return orElse();
  }
}

abstract class _Complete implements ActionReviewState {
  const factory _Complete() = _$CompleteImpl;
}

/// @nodoc
abstract class _$$ErrorImplCopyWith<$Res> {
  factory _$$ErrorImplCopyWith(
          _$ErrorImpl value, $Res Function(_$ErrorImpl) then) =
      __$$ErrorImplCopyWithImpl<$Res>;
  @useResult
  $Res call({List<ExtractedAction> actions, Set<String> selectedActionIds});
}

/// @nodoc
class __$$ErrorImplCopyWithImpl<$Res>
    extends _$ActionReviewStateCopyWithImpl<$Res, _$ErrorImpl>
    implements _$$ErrorImplCopyWith<$Res> {
  __$$ErrorImplCopyWithImpl(
      _$ErrorImpl _value, $Res Function(_$ErrorImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? actions = null,
    Object? selectedActionIds = null,
  }) {
    return _then(_$ErrorImpl(
      actions: null == actions
          ? _value._actions
          : actions // ignore: cast_nullable_to_non_nullable
              as List<ExtractedAction>,
      selectedActionIds: null == selectedActionIds
          ? _value._selectedActionIds
          : selectedActionIds // ignore: cast_nullable_to_non_nullable
              as Set<String>,
    ));
  }
}

/// @nodoc

class _$ErrorImpl implements _Error {
  const _$ErrorImpl(
      {final List<ExtractedAction> actions = const <ExtractedAction>[],
      final Set<String> selectedActionIds = const <String>{}})
      : _actions = actions,
        _selectedActionIds = selectedActionIds;

  final List<ExtractedAction> _actions;
  @override
  @JsonKey()
  List<ExtractedAction> get actions {
    if (_actions is EqualUnmodifiableListView) return _actions;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_actions);
  }

  final Set<String> _selectedActionIds;
  @override
  @JsonKey()
  Set<String> get selectedActionIds {
    if (_selectedActionIds is EqualUnmodifiableSetView)
      return _selectedActionIds;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableSetView(_selectedActionIds);
  }

  @override
  String toString() {
    return 'ActionReviewState.error(actions: $actions, selectedActionIds: $selectedActionIds)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ErrorImpl &&
            const DeepCollectionEquality().equals(other._actions, _actions) &&
            const DeepCollectionEquality()
                .equals(other._selectedActionIds, _selectedActionIds));
  }

  @override
  int get hashCode => Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_actions),
      const DeepCollectionEquality().hash(_selectedActionIds));

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$ErrorImplCopyWith<_$ErrorImpl> get copyWith =>
      __$$ErrorImplCopyWithImpl<_$ErrorImpl>(this, _$identity);

  @override
  @optionalTypeArgs
  TResult when<TResult extends Object?>({
    required TResult Function() idle,
    required TResult Function() extracting,
    required TResult Function(String reflectionId, DateTime reflectedAt,
            List<ExtractedAction> actions)
        reviewing,
    required TResult Function() saving,
    required TResult Function() complete,
    required TResult Function(
            List<ExtractedAction> actions, Set<String> selectedActionIds)
        error,
  }) {
    return error(actions, selectedActionIds);
  }

  @override
  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>({
    TResult? Function()? idle,
    TResult? Function()? extracting,
    TResult? Function(String reflectionId, DateTime reflectedAt,
            List<ExtractedAction> actions)?
        reviewing,
    TResult? Function()? saving,
    TResult? Function()? complete,
    TResult? Function(
            List<ExtractedAction> actions, Set<String> selectedActionIds)?
        error,
  }) {
    return error?.call(actions, selectedActionIds);
  }

  @override
  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>({
    TResult Function()? idle,
    TResult Function()? extracting,
    TResult Function(String reflectionId, DateTime reflectedAt,
            List<ExtractedAction> actions)?
        reviewing,
    TResult Function()? saving,
    TResult Function()? complete,
    TResult Function(
            List<ExtractedAction> actions, Set<String> selectedActionIds)?
        error,
    required TResult orElse(),
  }) {
    if (error != null) {
      return error(actions, selectedActionIds);
    }
    return orElse();
  }

  @override
  @optionalTypeArgs
  TResult map<TResult extends Object?>({
    required TResult Function(_Idle value) idle,
    required TResult Function(_Extracting value) extracting,
    required TResult Function(_Reviewing value) reviewing,
    required TResult Function(_Saving value) saving,
    required TResult Function(_Complete value) complete,
    required TResult Function(_Error value) error,
  }) {
    return error(this);
  }

  @override
  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>({
    TResult? Function(_Idle value)? idle,
    TResult? Function(_Extracting value)? extracting,
    TResult? Function(_Reviewing value)? reviewing,
    TResult? Function(_Saving value)? saving,
    TResult? Function(_Complete value)? complete,
    TResult? Function(_Error value)? error,
  }) {
    return error?.call(this);
  }

  @override
  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>({
    TResult Function(_Idle value)? idle,
    TResult Function(_Extracting value)? extracting,
    TResult Function(_Reviewing value)? reviewing,
    TResult Function(_Saving value)? saving,
    TResult Function(_Complete value)? complete,
    TResult Function(_Error value)? error,
    required TResult orElse(),
  }) {
    if (error != null) {
      return error(this);
    }
    return orElse();
  }
}

abstract class _Error implements ActionReviewState {
  const factory _Error(
      {final List<ExtractedAction> actions,
      final Set<String> selectedActionIds}) = _$ErrorImpl;

  List<ExtractedAction> get actions;
  Set<String> get selectedActionIds;
  @JsonKey(ignore: true)
  _$$ErrorImplCopyWith<_$ErrorImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
