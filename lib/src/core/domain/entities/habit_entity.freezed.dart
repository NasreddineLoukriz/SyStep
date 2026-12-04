// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'habit_entity.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

/// @nodoc
mixin _$HabitEntity {
  String get id => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  int get occurrenceCount => throw _privateConstructorUsedError;
  DateTime? get firstDetected => throw _privateConstructorUsedError;
  DateTime? get lastOccurrence => throw _privateConstructorUsedError;
  String? get impact => throw _privateConstructorUsedError;

  @JsonKey(ignore: true)
  $HabitEntityCopyWith<HabitEntity> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $HabitEntityCopyWith<$Res> {
  factory $HabitEntityCopyWith(
          HabitEntity value, $Res Function(HabitEntity) then) =
      _$HabitEntityCopyWithImpl<$Res, HabitEntity>;
  @useResult
  $Res call(
      {String id,
      String name,
      int occurrenceCount,
      DateTime? firstDetected,
      DateTime? lastOccurrence,
      String? impact});
}

/// @nodoc
class _$HabitEntityCopyWithImpl<$Res, $Val extends HabitEntity>
    implements $HabitEntityCopyWith<$Res> {
  _$HabitEntityCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? occurrenceCount = null,
    Object? firstDetected = freezed,
    Object? lastOccurrence = freezed,
    Object? impact = freezed,
  }) {
    return _then(_value.copyWith(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      name: null == name
          ? _value.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
      occurrenceCount: null == occurrenceCount
          ? _value.occurrenceCount
          : occurrenceCount // ignore: cast_nullable_to_non_nullable
              as int,
      firstDetected: freezed == firstDetected
          ? _value.firstDetected
          : firstDetected // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      lastOccurrence: freezed == lastOccurrence
          ? _value.lastOccurrence
          : lastOccurrence // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      impact: freezed == impact
          ? _value.impact
          : impact // ignore: cast_nullable_to_non_nullable
              as String?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$HabitEntityImplCopyWith<$Res>
    implements $HabitEntityCopyWith<$Res> {
  factory _$$HabitEntityImplCopyWith(
          _$HabitEntityImpl value, $Res Function(_$HabitEntityImpl) then) =
      __$$HabitEntityImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {String id,
      String name,
      int occurrenceCount,
      DateTime? firstDetected,
      DateTime? lastOccurrence,
      String? impact});
}

/// @nodoc
class __$$HabitEntityImplCopyWithImpl<$Res>
    extends _$HabitEntityCopyWithImpl<$Res, _$HabitEntityImpl>
    implements _$$HabitEntityImplCopyWith<$Res> {
  __$$HabitEntityImplCopyWithImpl(
      _$HabitEntityImpl _value, $Res Function(_$HabitEntityImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? occurrenceCount = null,
    Object? firstDetected = freezed,
    Object? lastOccurrence = freezed,
    Object? impact = freezed,
  }) {
    return _then(_$HabitEntityImpl(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      name: null == name
          ? _value.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
      occurrenceCount: null == occurrenceCount
          ? _value.occurrenceCount
          : occurrenceCount // ignore: cast_nullable_to_non_nullable
              as int,
      firstDetected: freezed == firstDetected
          ? _value.firstDetected
          : firstDetected // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      lastOccurrence: freezed == lastOccurrence
          ? _value.lastOccurrence
          : lastOccurrence // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      impact: freezed == impact
          ? _value.impact
          : impact // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// @nodoc

class _$HabitEntityImpl implements _HabitEntity {
  const _$HabitEntityImpl(
      {required this.id,
      required this.name,
      required this.occurrenceCount,
      required this.firstDetected,
      required this.lastOccurrence,
      this.impact});

  @override
  final String id;
  @override
  final String name;
  @override
  final int occurrenceCount;
  @override
  final DateTime? firstDetected;
  @override
  final DateTime? lastOccurrence;
  @override
  final String? impact;

  @override
  String toString() {
    return 'HabitEntity(id: $id, name: $name, occurrenceCount: $occurrenceCount, firstDetected: $firstDetected, lastOccurrence: $lastOccurrence, impact: $impact)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$HabitEntityImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.occurrenceCount, occurrenceCount) ||
                other.occurrenceCount == occurrenceCount) &&
            (identical(other.firstDetected, firstDetected) ||
                other.firstDetected == firstDetected) &&
            (identical(other.lastOccurrence, lastOccurrence) ||
                other.lastOccurrence == lastOccurrence) &&
            (identical(other.impact, impact) || other.impact == impact));
  }

  @override
  int get hashCode => Object.hash(runtimeType, id, name, occurrenceCount,
      firstDetected, lastOccurrence, impact);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$HabitEntityImplCopyWith<_$HabitEntityImpl> get copyWith =>
      __$$HabitEntityImplCopyWithImpl<_$HabitEntityImpl>(this, _$identity);
}

abstract class _HabitEntity implements HabitEntity {
  const factory _HabitEntity(
      {required final String id,
      required final String name,
      required final int occurrenceCount,
      required final DateTime? firstDetected,
      required final DateTime? lastOccurrence,
      final String? impact}) = _$HabitEntityImpl;

  @override
  String get id;
  @override
  String get name;
  @override
  int get occurrenceCount;
  @override
  DateTime? get firstDetected;
  @override
  DateTime? get lastOccurrence;
  @override
  String? get impact;
  @override
  @JsonKey(ignore: true)
  _$$HabitEntityImplCopyWith<_$HabitEntityImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
