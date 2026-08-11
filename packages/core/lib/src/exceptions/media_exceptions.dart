/// Comprehensive media error handling system
/// 
/// This file defines all media-related errors, recovery strategies,
/// and user-friendly error messages for the media control system.

/// Enumeration of all possible media errors
enum MediaError {
  /// Media system failed to initialize
  initializationFailed,
  
  /// Audio file not found or inaccessible
  fileNotFound,
  
  /// Playback failed due to codec or format issues
  playbackFailed,
  
  /// Platform-specific audio system error
  platformError,
  
  /// Network error for remote media
  networkError,
  
  /// Invalid volume value provided
  invalidVolume,
  
  /// Media action not supported on current platform
  unsupportedAction,
  
  /// No media currently loaded
  noMediaLoaded,
  
  /// Audio session interrupted
  audioSessionInterrupted,
  
  /// Insufficient permissions for audio playback
  permissionDenied,
  
  /// System audio device unavailable
  audioDeviceUnavailable,
  
  /// Timeout during media operation
  operationTimeout,
}

/// Extension to provide user-friendly error messages
extension MediaErrorMessages on MediaError {
  /// Get user-friendly error message
  String get message {
    switch (this) {
      case MediaError.initializationFailed:
        return 'Media player failed to initialize. Please restart the app.';
      case MediaError.fileNotFound:
        return 'Audio file not found. Please check if the file exists.';
      case MediaError.playbackFailed:
        return 'Unable to play this audio file. The format may not be supported.';
      case MediaError.platformError:
        return 'Audio system error. Please check your audio settings.';
      case MediaError.networkError:
        return 'Network connection failed. Please check your internet connection.';
      case MediaError.invalidVolume:
        return 'Invalid volume level. Volume must be between 0% and 100%.';
      case MediaError.unsupportedAction:
        return 'This action is not supported on your device.';
      case MediaError.noMediaLoaded:
        return 'No media loaded. Please select a track to play.';
      case MediaError.audioSessionInterrupted:
        return 'Audio playback was interrupted. Tap to resume.';
      case MediaError.permissionDenied:
        return 'Audio permission denied. Please grant audio permissions in settings.';
      case MediaError.audioDeviceUnavailable:
        return 'No audio device available. Please connect speakers or headphones.';
      case MediaError.operationTimeout:
        return 'Operation timed out. Please try again.';
    }
  }

  /// Get technical error message for debugging
  String get technicalMessage {
    switch (this) {
      case MediaError.initializationFailed:
        return 'AudioPlayer initialization failed or timed out';
      case MediaError.fileNotFound:
        return 'Asset or file path could not be resolved';
      case MediaError.playbackFailed:
        return 'AudioPlayer.play() threw exception or returned error state';
      case MediaError.platformError:
        return 'Platform channel method call failed';
      case MediaError.networkError:
        return 'HTTP request failed or network unreachable';
      case MediaError.invalidVolume:
        return 'Volume value outside range [0.0, 1.0]';
      case MediaError.unsupportedAction:
        return 'MediaAction not implemented for current platform';
      case MediaError.noMediaLoaded:
        return 'currentTrack is null when media action attempted';
      case MediaError.audioSessionInterrupted:
        return 'AVAudioSession/AudioManager interrupted playback';
      case MediaError.permissionDenied:
        return 'RECORD_AUDIO or similar permission not granted';
      case MediaError.audioDeviceUnavailable:
        return 'No audio output device detected by system';
      case MediaError.operationTimeout:
        return 'Operation exceeded maximum allowed time';
    }
  }

  /// Get suggested recovery action
  String get recoveryAction {
    switch (this) {
      case MediaError.initializationFailed:
        return 'Restart the application';
      case MediaError.fileNotFound:
        return 'Select a different audio file';
      case MediaError.playbackFailed:
        return 'Try a different audio format';
      case MediaError.platformError:
        return 'Check system audio settings';
      case MediaError.networkError:
        return 'Check internet connection and retry';
      case MediaError.invalidVolume:
        return 'Use volume between 0% and 100%';
      case MediaError.unsupportedAction:
        return 'Use alternative controls';
      case MediaError.noMediaLoaded:
        return 'Select a track from the playlist';
      case MediaError.audioSessionInterrupted:
        return 'Tap play to resume';
      case MediaError.permissionDenied:
        return 'Grant audio permissions in device settings';
      case MediaError.audioDeviceUnavailable:
        return 'Connect audio output device';
      case MediaError.operationTimeout:
        return 'Try the operation again';
    }
  }

  /// Whether this error allows automatic retry
  bool get canAutoRetry {
    switch (this) {
      case MediaError.networkError:
      case MediaError.operationTimeout:
      case MediaError.audioSessionInterrupted:
        return true;
      case MediaError.initializationFailed:
      case MediaError.fileNotFound:
      case MediaError.playbackFailed:
      case MediaError.platformError:
      case MediaError.invalidVolume:
      case MediaError.unsupportedAction:
      case MediaError.noMediaLoaded:
      case MediaError.permissionDenied:
      case MediaError.audioDeviceUnavailable:
        return false;
    }
  }

  /// Maximum number of automatic retries for this error
  int get maxRetries {
    switch (this) {
      case MediaError.networkError:
        return 3;
      case MediaError.operationTimeout:
        return 2;
      case MediaError.audioSessionInterrupted:
        return 1;
      default:
        return 0;
    }
  }
}

/// Base exception for media operations
abstract class MediaException implements Exception {
  const MediaException(this.error, [this.cause, this.context]);
  
  final MediaError error;
  final dynamic cause;
  final Map<String, dynamic>? context;

  @override
  String toString() {
    final buffer = StringBuffer('MediaException: ${error.message}');
    if (cause != null) {
      buffer.write(' (cause: $cause)');
    }
    if (context != null && context!.isNotEmpty) {
      buffer.write(' (context: $context)');
    }
    return buffer.toString();
  }

  /// Get user-friendly error message
  String get userMessage => error.message;
  
  /// Get technical error message for debugging
  String get technicalMessage => error.technicalMessage;
  
  /// Get suggested recovery action
  String get recoveryAction => error.recoveryAction;
  
  /// Whether this error can be automatically retried
  bool get canAutoRetry => error.canAutoRetry;
  
  /// Maximum number of automatic retries
  int get maxRetries => error.maxRetries;
}

/// Exception for media initialization failures
class MediaInitializationException extends MediaException {
  const MediaInitializationException([dynamic cause, Map<String, dynamic>? context])
      : super(MediaError.initializationFailed, cause, context);
}

/// Exception for file not found errors
class MediaFileNotFoundException extends MediaException {
  const MediaFileNotFoundException([dynamic cause, Map<String, dynamic>? context])
      : super(MediaError.fileNotFound, cause, context);
}

/// Exception for playback failures
class MediaPlaybackException extends MediaException {
  const MediaPlaybackException([dynamic cause, Map<String, dynamic>? context])
      : super(MediaError.playbackFailed, cause, context);
}

/// Exception for platform-specific errors
class MediaPlatformException extends MediaException {
  const MediaPlatformException([dynamic cause, Map<String, dynamic>? context])
      : super(MediaError.platformError, cause, context);
}

/// Exception for network-related errors
class MediaNetworkException extends MediaException {
  const MediaNetworkException([dynamic cause, Map<String, dynamic>? context])
      : super(MediaError.networkError, cause, context);
}

/// Exception for invalid volume values
class MediaInvalidVolumeException extends MediaException {
  const MediaInvalidVolumeException([dynamic cause, Map<String, dynamic>? context])
      : super(MediaError.invalidVolume, cause, context);
}

/// Exception for unsupported actions
class MediaUnsupportedActionException extends MediaException {
  const MediaUnsupportedActionException([dynamic cause, Map<String, dynamic>? context])
      : super(MediaError.unsupportedAction, cause, context);
}

/// Exception for no media loaded
class MediaNoMediaLoadedException extends MediaException {
  const MediaNoMediaLoadedException([dynamic cause, Map<String, dynamic>? context])
      : super(MediaError.noMediaLoaded, cause, context);
}

/// Exception for audio session interruptions
class MediaAudioSessionInterruptedException extends MediaException {
  const MediaAudioSessionInterruptedException([dynamic cause, Map<String, dynamic>? context])
      : super(MediaError.audioSessionInterrupted, cause, context);
}

/// Exception for permission denied errors
class MediaPermissionDeniedException extends MediaException {
  const MediaPermissionDeniedException([dynamic cause, Map<String, dynamic>? context])
      : super(MediaError.permissionDenied, cause, context);
}

/// Exception for audio device unavailable
class MediaAudioDeviceUnavailableException extends MediaException {
  const MediaAudioDeviceUnavailableException([dynamic cause, Map<String, dynamic>? context])
      : super(MediaError.audioDeviceUnavailable, cause, context);
}

/// Exception for operation timeouts
class MediaOperationTimeoutException extends MediaException {
  const MediaOperationTimeoutException([dynamic cause, Map<String, dynamic>? context])
      : super(MediaError.operationTimeout, cause, context);
}