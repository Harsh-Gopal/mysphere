/// Sync modes supported by the app
enum SyncMode {
  local('local'),    // LAN via WebSocket + mDNS
  cloud('cloud');    // Firebase Realtime DB + FCM

  const SyncMode(this.value);
  final String value;

  static SyncMode fromString(String value) {
    return SyncMode.values.firstWhere(
      (mode) => mode.value == value,
      orElse: () => throw ArgumentError('Unknown sync mode: $value'),
    );
  }
}