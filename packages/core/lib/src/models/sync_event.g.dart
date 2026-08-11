// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sync_event.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$SyncEventImpl _$$SyncEventImplFromJson(Map<String, dynamic> json) =>
    _$SyncEventImpl(
      id: json['id'] as String,
      deviceId: json['deviceId'] as String,
      eventType: json['eventType'] as String,
      data: json['data'] as Map<String, dynamic>,
      timestamp: DateTime.parse(json['timestamp'] as String),
      targetDeviceId: json['targetDeviceId'] as String?,
    );

Map<String, dynamic> _$$SyncEventImplToJson(_$SyncEventImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'deviceId': instance.deviceId,
      'eventType': instance.eventType,
      'data': instance.data,
      'timestamp': instance.timestamp.toIso8601String(),
      'targetDeviceId': instance.targetDeviceId,
    };
