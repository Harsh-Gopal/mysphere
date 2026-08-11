/// Supported device types in the ecosystem
enum DeviceType {
  android('android'),
  macOS('macos'),
  windows('windows');

  const DeviceType(this.value);
  final String value;

  static DeviceType fromString(String value) {
    return DeviceType.values.firstWhere(
      (type) => type.value == value,
      orElse: () => throw ArgumentError('Unknown device type: $value'),
    );
  }
}