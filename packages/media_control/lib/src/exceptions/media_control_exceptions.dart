import 'package:core/core.dart';

/// Base exception for media control operations
class MediaControlException extends SyncException {
  const MediaControlException(super.message, [super.cause]);
}

/// Exception thrown when media platform is not available
class MediaPlatformNotAvailableException extends MediaControlException {
  const MediaPlatformNotAvailableException(super.message, [super.cause]);
}

/// Exception thrown when volume is out of valid range
class InvalidVolumeException extends MediaControlException {
  const InvalidVolumeException(super.message, [super.cause]);
}

/// Exception thrown when media action is not supported
class UnsupportedMediaActionException extends MediaControlException {
  const UnsupportedMediaActionException(super.message, [super.cause]);
}

/// Exception thrown when no media is currently playing
class NoMediaPlayingException extends MediaControlException {
  const NoMediaPlayingException(super.message, [super.cause]);
}