// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sync_event.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

SyncEvent _$SyncEventFromJson(Map<String, dynamic> json) {
  return _SyncEvent.fromJson(json);
}

/// @nodoc
mixin _$SyncEvent {
  String get id => throw _privateConstructorUsedError;
  String get deviceId => throw _privateConstructorUsedError;
  String get eventType => throw _privateConstructorUsedError;
  Map<String, dynamic> get data => throw _privateConstructorUsedError;
  DateTime get timestamp => throw _privateConstructorUsedError;
  String? get targetDeviceId => throw _privateConstructorUsedError;

  /// Serializes this SyncEvent to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of SyncEvent
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $SyncEventCopyWith<SyncEvent> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $SyncEventCopyWith<$Res> {
  factory $SyncEventCopyWith(SyncEvent value, $Res Function(SyncEvent) then) =
      _$SyncEventCopyWithImpl<$Res, SyncEvent>;
  @useResult
  $Res call(
      {String id,
      String deviceId,
      String eventType,
      Map<String, dynamic> data,
      DateTime timestamp,
      String? targetDeviceId});
}

/// @nodoc
class _$SyncEventCopyWithImpl<$Res, $Val extends SyncEvent>
    implements $SyncEventCopyWith<$Res> {
  _$SyncEventCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of SyncEvent
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? deviceId = null,
    Object? eventType = null,
    Object? data = null,
    Object? timestamp = null,
    Object? targetDeviceId = freezed,
  }) {
    return _then(_value.copyWith(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      deviceId: null == deviceId
          ? _value.deviceId
          : deviceId // ignore: cast_nullable_to_non_nullable
              as String,
      eventType: null == eventType
          ? _value.eventType
          : eventType // ignore: cast_nullable_to_non_nullable
              as String,
      data: null == data
          ? _value.data
          : data // ignore: cast_nullable_to_non_nullable
              as Map<String, dynamic>,
      timestamp: null == timestamp
          ? _value.timestamp
          : timestamp // ignore: cast_nullable_to_non_nullable
              as DateTime,
      targetDeviceId: freezed == targetDeviceId
          ? _value.targetDeviceId
          : targetDeviceId // ignore: cast_nullable_to_non_nullable
              as String?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$SyncEventImplCopyWith<$Res>
    implements $SyncEventCopyWith<$Res> {
  factory _$$SyncEventImplCopyWith(
          _$SyncEventImpl value, $Res Function(_$SyncEventImpl) then) =
      __$$SyncEventImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {String id,
      String deviceId,
      String eventType,
      Map<String, dynamic> data,
      DateTime timestamp,
      String? targetDeviceId});
}

/// @nodoc
class __$$SyncEventImplCopyWithImpl<$Res>
    extends _$SyncEventCopyWithImpl<$Res, _$SyncEventImpl>
    implements _$$SyncEventImplCopyWith<$Res> {
  __$$SyncEventImplCopyWithImpl(
      _$SyncEventImpl _value, $Res Function(_$SyncEventImpl) _then)
      : super(_value, _then);

  /// Create a copy of SyncEvent
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? deviceId = null,
    Object? eventType = null,
    Object? data = null,
    Object? timestamp = null,
    Object? targetDeviceId = freezed,
  }) {
    return _then(_$SyncEventImpl(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      deviceId: null == deviceId
          ? _value.deviceId
          : deviceId // ignore: cast_nullable_to_non_nullable
              as String,
      eventType: null == eventType
          ? _value.eventType
          : eventType // ignore: cast_nullable_to_non_nullable
              as String,
      data: null == data
          ? _value._data
          : data // ignore: cast_nullable_to_non_nullable
              as Map<String, dynamic>,
      timestamp: null == timestamp
          ? _value.timestamp
          : timestamp // ignore: cast_nullable_to_non_nullable
              as DateTime,
      targetDeviceId: freezed == targetDeviceId
          ? _value.targetDeviceId
          : targetDeviceId // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$SyncEventImpl implements _SyncEvent {
  const _$SyncEventImpl(
      {required this.id,
      required this.deviceId,
      required this.eventType,
      required final Map<String, dynamic> data,
      required this.timestamp,
      this.targetDeviceId})
      : _data = data;

  factory _$SyncEventImpl.fromJson(Map<String, dynamic> json) =>
      _$$SyncEventImplFromJson(json);

  @override
  final String id;
  @override
  final String deviceId;
  @override
  final String eventType;
  final Map<String, dynamic> _data;
  @override
  Map<String, dynamic> get data {
    if (_data is EqualUnmodifiableMapView) return _data;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(_data);
  }

  @override
  final DateTime timestamp;
  @override
  final String? targetDeviceId;

  @override
  String toString() {
    return 'SyncEvent(id: $id, deviceId: $deviceId, eventType: $eventType, data: $data, timestamp: $timestamp, targetDeviceId: $targetDeviceId)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$SyncEventImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.deviceId, deviceId) ||
                other.deviceId == deviceId) &&
            (identical(other.eventType, eventType) ||
                other.eventType == eventType) &&
            const DeepCollectionEquality().equals(other._data, _data) &&
            (identical(other.timestamp, timestamp) ||
                other.timestamp == timestamp) &&
            (identical(other.targetDeviceId, targetDeviceId) ||
                other.targetDeviceId == targetDeviceId));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, id, deviceId, eventType,
      const DeepCollectionEquality().hash(_data), timestamp, targetDeviceId);

  /// Create a copy of SyncEvent
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$SyncEventImplCopyWith<_$SyncEventImpl> get copyWith =>
      __$$SyncEventImplCopyWithImpl<_$SyncEventImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$SyncEventImplToJson(
      this,
    );
  }
}

abstract class _SyncEvent implements SyncEvent {
  const factory _SyncEvent(
      {required final String id,
      required final String deviceId,
      required final String eventType,
      required final Map<String, dynamic> data,
      required final DateTime timestamp,
      final String? targetDeviceId}) = _$SyncEventImpl;

  factory _SyncEvent.fromJson(Map<String, dynamic> json) =
      _$SyncEventImpl.fromJson;

  @override
  String get id;
  @override
  String get deviceId;
  @override
  String get eventType;
  @override
  Map<String, dynamic> get data;
  @override
  DateTime get timestamp;
  @override
  String? get targetDeviceId;

  /// Create a copy of SyncEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$SyncEventImplCopyWith<_$SyncEventImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
