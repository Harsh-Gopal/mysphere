import 'dart:async';
import 'dart:math';

import 'package:core/src/exceptions/media_exceptions.dart';
import 'package:core/src/models/media_state.dart';
import 'package:core/src/utils/logger.dart';

/// Comprehensive error handling and recovery service for media operations
class MediaErrorHandler {
  static const Duration _baseRetryDelay = Duration(milliseconds: 500);
  static const Duration _maxRetryDelay = Duration(seconds: 5);
  static const int _maxRetryAttempts = 3;

  final Map<String, int> _retryAttempts = {};
  final Map<String, DateTime> _lastRetryTime = {};
  final Random _random = Random();

  /// Handle a media error and determine recovery strategy
  MediaErrorResult handleError(
    MediaException error, 
    MediaState currentState, {
    String? operationId,
  }) {
    final errorId = operationId ?? _generateErrorId();
    
    AppLogger.error('MediaError occurred: ${error.error}', error);

    // Update state with error information
    final errorState = currentState.copyWith(
      lastError: error.userMessage,
      playbackState: _getErrorPlaybackState(error.error, currentState.playbackState),
    );

    // Determine if we should attempt automatic retry
    if (error.canAutoRetry && _shouldRetry(errorId, error)) {
      return MediaErrorResult.retry(
        errorState: errorState,
        retryDelay: _calculateRetryDelay(errorId),
        retryAction: () => _performRetry(errorId, error),
      );
    }

    // Return manual recovery result
    return MediaErrorResult.manual(
      errorState: errorState,
      recoveryAction: error.recoveryAction,
      canRetry: _canManualRetry(error.error),
    );
  }

  /// Handle initialization timeout specifically
  MediaErrorResult handleInitializationTimeout(MediaState currentState) {
    final error = MediaInitializationException(
      'Media system initialization timed out',
      {'timeout': 'watchdog_timer'},
    );

    AppLogger.error('Media initialization timeout');

    return MediaErrorResult.manual(
      errorState: currentState.copyWith(
        lastError: 'Media system not initialized. Tap retry to reinitialize.',
        playbackState: PlaybackState.stopped,
      ),
      recoveryAction: 'Tap retry to reinitialize media system',
      canRetry: true,
    );
  }

  /// Perform automatic retry with exponential backoff
  Future<void> _performRetry(String errorId, MediaException error) async {
    final attempts = _retryAttempts[errorId] ?? 0;
    _retryAttempts[errorId] = attempts + 1;
    _lastRetryTime[errorId] = DateTime.now();

    final delay = _calculateRetryDelay(errorId);
    
    AppLogger.info('Performing automatic retry');

    await Future.delayed(delay);
  }

  /// Calculate retry delay with exponential backoff and jitter
  Duration _calculateRetryDelay(String errorId) {
    final attempts = _retryAttempts[errorId] ?? 0;
    final baseDelay = _baseRetryDelay.inMilliseconds;
    final exponentialDelay = baseDelay * pow(2, attempts);
    
    // Add jitter (±25% of delay)
    final jitter = (exponentialDelay * 0.25 * (_random.nextDouble() - 0.5)).round();
    final totalDelay = exponentialDelay + jitter;
    
    // Cap at maximum delay
    final cappedDelay = totalDelay.clamp(baseDelay, _maxRetryDelay.inMilliseconds);
    
    return Duration(milliseconds: cappedDelay.round());
  }

  /// Check if we should attempt automatic retry
  bool _shouldRetry(String errorId, MediaException error) {
    final attempts = _retryAttempts[errorId] ?? 0;
    
    // Check if we've exceeded max retries
    if (attempts >= error.maxRetries) {
      return false;
    }

    // Check if we're retrying too frequently
    final lastRetry = _lastRetryTime[errorId];
    if (lastRetry != null) {
      final timeSinceLastRetry = DateTime.now().difference(lastRetry);
      if (timeSinceLastRetry < Duration(seconds: 1)) {
        return false;
      }
    }

    return true;
  }

  /// Determine appropriate playback state for error
  PlaybackState _getErrorPlaybackState(MediaError error, PlaybackState currentState) {
    switch (error) {
      case MediaError.audioSessionInterrupted:
        // Keep current state for interruptions
        return currentState;
      case MediaError.networkError:
      case MediaError.operationTimeout:
        // Keep current state for temporary errors
        return currentState;
      case MediaError.initializationFailed:
      case MediaError.fileNotFound:
      case MediaError.playbackFailed:
      case MediaError.platformError:
      case MediaError.permissionDenied:
      case MediaError.audioDeviceUnavailable:
        // Stop playback for serious errors
        return PlaybackState.stopped;
      case MediaError.invalidVolume:
      case MediaError.unsupportedAction:
      case MediaError.noMediaLoaded:
        // Keep current state for user errors
        return currentState;
    }
  }

  /// Check if manual retry is possible for this error
  bool _canManualRetry(MediaError error) {
    switch (error) {
      case MediaError.initializationFailed:
      case MediaError.networkError:
      case MediaError.operationTimeout:
      case MediaError.audioSessionInterrupted:
      case MediaError.playbackFailed:
        return true;
      case MediaError.fileNotFound:
      case MediaError.platformError:
      case MediaError.invalidVolume:
      case MediaError.unsupportedAction:
      case MediaError.noMediaLoaded:
      case MediaError.permissionDenied:
      case MediaError.audioDeviceUnavailable:
        return false;
    }
  }

  /// Reset retry attempts for a specific operation
  void resetRetryAttempts(String errorId) {
    _retryAttempts.remove(errorId);
    _lastRetryTime.remove(errorId);
  }

  /// Clear all retry state
  void clearRetryState() {
    _retryAttempts.clear();
    _lastRetryTime.clear();
  }

  /// Generate unique error ID for tracking retries
  String _generateErrorId() {
    return 'error_${DateTime.now().millisecondsSinceEpoch}_${_random.nextInt(1000)}';
  }

  /// Create MediaException from generic Exception
  static MediaException createFromException(Exception exception, {Map<String, dynamic>? context}) {
    if (exception is MediaException) {
      return exception;
    }

    // Map common exceptions to appropriate MediaException types
    final message = exception.toString().toLowerCase();
    
    if (message.contains('file not found') || message.contains('asset not found')) {
      return MediaFileNotFoundException(exception, context);
    }
    
    if (message.contains('network') || message.contains('connection')) {
      return MediaNetworkException(exception, context);
    }
    
    if (message.contains('permission') || message.contains('denied')) {
      return MediaPermissionDeniedException(exception, context);
    }
    
    if (message.contains('timeout')) {
      return MediaOperationTimeoutException(exception, context);
    }
    
    if (message.contains('platform') || message.contains('channel')) {
      return MediaPlatformException(exception, context);
    }
    
    // Default to playback exception
    return MediaPlaybackException(exception, context);
  }
}

/// Result of error handling operation
class MediaErrorResult {
  const MediaErrorResult._({
    required this.errorState,
    required this.shouldRetry,
    this.retryDelay,
    this.retryAction,
    this.recoveryAction,
    this.canRetry = false,
  });

  /// Create result for automatic retry
  factory MediaErrorResult.retry({
    required MediaState errorState,
    required Duration retryDelay,
    required Future<void> Function() retryAction,
  }) {
    return MediaErrorResult._(
      errorState: errorState,
      shouldRetry: true,
      retryDelay: retryDelay,
      retryAction: retryAction,
      canRetry: true,
    );
  }

  /// Create result for manual recovery
  factory MediaErrorResult.manual({
    required MediaState errorState,
    required String recoveryAction,
    required bool canRetry,
  }) {
    return MediaErrorResult._(
      errorState: errorState,
      shouldRetry: false,
      recoveryAction: recoveryAction,
      canRetry: canRetry,
    );
  }

  final MediaState errorState;
  final bool shouldRetry;
  final Duration? retryDelay;
  final Future<void> Function()? retryAction;
  final String? recoveryAction;
  final bool canRetry;
}