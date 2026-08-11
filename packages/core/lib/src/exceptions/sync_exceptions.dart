/// Base exception for sync operations
abstract class SyncException implements Exception {
  const SyncException(this.message, [this.cause]);
  
  final String message;
  final dynamic cause;

  @override
  String toString() => 'SyncException: $message${cause != null ? ' (cause: $cause)' : ''}';
}

/// Network-related sync exceptions
class NetworkSyncException extends SyncException {
  const NetworkSyncException(super.message, [super.cause]);
}

/// Device discovery exceptions
class DeviceDiscoveryException extends SyncException {
  const DeviceDiscoveryException(super.message, [super.cause]);
}

/// Platform channel exceptions
class PlatformChannelException extends SyncException {
  const PlatformChannelException(super.message, [super.cause]);
}