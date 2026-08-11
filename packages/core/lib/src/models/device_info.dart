import 'package:freezed_annotation/freezed_annotation.dart';
import '../enums/device_type.dart';

part 'device_info.freezed.dart';
part 'device_info.g.dart';

/// Device information for identification in the ecosystem
@freezed
class DeviceInfo with _$DeviceInfo {
  const factory DeviceInfo({
    required String id,
    required String name,
    required DeviceType type,
    required String version,
    required DateTime lastSeen,
    @Default(true) bool isOnline,
  }) = _DeviceInfo;

  factory DeviceInfo.fromJson(Map<String, dynamic> json) =>
      _$DeviceInfoFromJson(json);
}