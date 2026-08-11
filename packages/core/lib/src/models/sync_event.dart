import 'package:freezed_annotation/freezed_annotation.dart';

part 'sync_event.freezed.dart';
part 'sync_event.g.dart';

/// Base sync event that all feature modules extend
@freezed
class SyncEvent with _$SyncEvent {
  const factory SyncEvent({
    required String id,
    required String deviceId,
    required String eventType,
    required Map<String, dynamic> data,
    required DateTime timestamp,
    String? targetDeviceId, // null = broadcast to all
  }) = _SyncEvent;

  factory SyncEvent.fromJson(Map<String, dynamic> json) =>
      _$SyncEventFromJson(json);
}