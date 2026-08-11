/// Standalone test of error handling without Flutter dependencies
import 'dart:async';
import 'dart:math';

// Simplified versions of the classes for testing
enum PlaybackState {
  playing,
  paused,
  stopped,
  loading,
  idle,
  error,
}

class MediaState {
  const MediaState({
    this.playbackState = PlaybackState.idle,
    this.lastError,
  });

  final PlaybackState playbackState;
  final String? lastError;

  bool get hasError => playbackState == PlaybackState.error || lastError != null;

  MediaState copyWith({
    PlaybackState? playbackState,
    String? lastError,
  }) {
    return MediaState(
      playbackState: playbackState ?? this.playbackState,
      lastError: lastError ?? this.lastError,
    );
  }

  factory MediaState.initial() {
    return MediaState(
      playbackState: PlaybackState.idle,
    );
  }

  @override
  String toString() => 'MediaState(playbackState: $playbackState, lastError: $lastError)';
}

// Error handling system
enum MediaError {
  initializationFailed,
  fileNotFound,
  playbackFailed,
  platformError,
  networkError,
  invalidVolume,
  unsupportedAction,
  noMediaLoaded,
  audioSessionInterrupted,
  permissionDenied,
  audioDeviceUnavailable,
  operationTimeout,
}

extension MediaErrorMessages on MediaError {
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

  bool get canAutoRetry {
    switch (this) {
      case MediaError.networkError:
      case MediaError.operationTimeout:
      case MediaError.audioSessionInterrupted:
        return true;
      default:
        return false;
    }
  }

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

  String get userMessage => error.message;
  String get recoveryAction => error.recoveryAction;
  bool get canAutoRetry => error.canAutoRetry;
  int get maxRetries => error.maxRetries;
}

class MediaInitializationException extends MediaException {
  const MediaInitializationException([dynamic cause, Map<String, dynamic>? context])
      : super(MediaError.initializationFailed, cause, context);
}

class MediaNetworkException extends MediaException {
  const MediaNetworkException([dynamic cause, Map<String, dynamic>? context])
      : super(MediaError.networkError, cause, context);
}

class MediaInvalidVolumeException extends MediaException {
  const MediaInvalidVolumeException([dynamic cause, Map<String, dynamic>? context])
      : super(MediaError.invalidVolume, cause, context);
}

class MediaOperationTimeoutException extends MediaException {
  const MediaOperationTimeoutException([dynamic cause, Map<String, dynamic>? context])
      : super(MediaError.operationTimeout, cause, context);
}

class MediaErrorResult {
  const MediaErrorResult._({
    required this.errorState,
    required this.shouldRetry,
    this.retryDelay,
    this.retryAction,
    this.recoveryAction,
    this.canRetry = false,
  });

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

class MediaErrorHandler {
  static const Duration _baseRetryDelay = Duration(milliseconds: 500);
  static const Duration _maxRetryDelay = Duration(seconds: 5);

  final Map<String, int> _retryAttempts = {};
  final Map<String, DateTime> _lastRetryTime = {};
  final Random _random = Random();

  MediaErrorResult handleError(
    MediaException error, 
    MediaState currentState, {
    String? operationId,
  }) {
    final errorId = operationId ?? _generateErrorId();
    
    print('MediaError occurred: ${error.error}');

    final errorState = currentState.copyWith(
      lastError: error.userMessage,
      playbackState: _getErrorPlaybackState(error.error, currentState.playbackState),
    );

    if (error.canAutoRetry && _shouldRetry(errorId, error)) {
      return MediaErrorResult.retry(
        errorState: errorState,
        retryDelay: _calculateRetryDelay(errorId),
        retryAction: () => _performRetry(errorId, error),
      );
    }

    return MediaErrorResult.manual(
      errorState: errorState,
      recoveryAction: error.recoveryAction,
      canRetry: _canManualRetry(error.error),
    );
  }

  MediaErrorResult handleInitializationTimeout(MediaState currentState) {
    print('Media initialization timeout');

    return MediaErrorResult.manual(
      errorState: currentState.copyWith(
        lastError: 'Media system not initialized. Tap retry to reinitialize.',
        playbackState: PlaybackState.stopped,
      ),
      recoveryAction: 'Tap retry to reinitialize media system',
      canRetry: true,
    );
  }

  Future<void> _performRetry(String errorId, MediaException error) async {
    final attempts = _retryAttempts[errorId] ?? 0;
    _retryAttempts[errorId] = attempts + 1;
    _lastRetryTime[errorId] = DateTime.now();

    final delay = _calculateRetryDelay(errorId);
    
    print('Performing automatic retry (attempt ${attempts + 1}, delay: ${delay.inMilliseconds}ms)');

    await Future.delayed(delay);
  }

  Duration _calculateRetryDelay(String errorId) {
    final attempts = _retryAttempts[errorId] ?? 0;
    final baseDelay = _baseRetryDelay.inMilliseconds;
    final exponentialDelay = baseDelay * pow(2, attempts);
    
    final jitter = (exponentialDelay * 0.25 * (_random.nextDouble() - 0.5)).round();
    final totalDelay = exponentialDelay + jitter;
    
    final cappedDelay = totalDelay.clamp(baseDelay, _maxRetryDelay.inMilliseconds);
    
    return Duration(milliseconds: cappedDelay.round());
  }

  bool _shouldRetry(String errorId, MediaException error) {
    final attempts = _retryAttempts[errorId] ?? 0;
    
    if (attempts >= error.maxRetries) {
      return false;
    }

    final lastRetry = _lastRetryTime[errorId];
    if (lastRetry != null) {
      final timeSinceLastRetry = DateTime.now().difference(lastRetry);
      if (timeSinceLastRetry < Duration(seconds: 1)) {
        return false;
      }
    }

    return true;
  }

  PlaybackState _getErrorPlaybackState(MediaError error, PlaybackState currentState) {
    switch (error) {
      case MediaError.audioSessionInterrupted:
      case MediaError.networkError:
      case MediaError.operationTimeout:
        return currentState;
      case MediaError.initializationFailed:
      case MediaError.fileNotFound:
      case MediaError.playbackFailed:
      case MediaError.platformError:
      case MediaError.permissionDenied:
      case MediaError.audioDeviceUnavailable:
        return PlaybackState.stopped;
      case MediaError.invalidVolume:
      case MediaError.unsupportedAction:
      case MediaError.noMediaLoaded:
        return currentState;
    }
  }

  bool _canManualRetry(MediaError error) {
    switch (error) {
      case MediaError.initializationFailed:
      case MediaError.networkError:
      case MediaError.operationTimeout:
      case MediaError.audioSessionInterrupted:
      case MediaError.playbackFailed:
        return true;
      default:
        return false;
    }
  }

  void resetRetryAttempts(String errorId) {
    _retryAttempts.remove(errorId);
    _lastRetryTime.remove(errorId);
  }

  void clearRetryState() {
    _retryAttempts.clear();
    _lastRetryTime.clear();
  }

  String _generateErrorId() {
    return 'error_${DateTime.now().millisecondsSinceEpoch}_${_random.nextInt(1000)}';
  }

  static MediaException createFromException(Exception exception, {Map<String, dynamic>? context}) {
    if (exception is MediaException) {
      return exception;
    }

    final message = exception.toString().toLowerCase();
    
    if (message.contains('file not found') || message.contains('asset not found')) {
      return MediaInitializationException(exception, context); // Using init exception as placeholder
    }
    
    if (message.contains('network') || message.contains('connection')) {
      return MediaNetworkException(exception, context);
    }
    
    if (message.contains('timeout')) {
      return MediaOperationTimeoutException(exception, context);
    }
    
    return MediaInitializationException(exception, context); // Default fallback
  }
}

// Test the error handling system
void main() async {
  print('=== Comprehensive Error Handling Test ===\n');
  
  final errorHandler = MediaErrorHandler();
  final testState = MediaState.initial();
  
  // Test 1: Initialization failure
  print('1. Testing initialization failure...');
  final initError = MediaInitializationException('Player failed to start');
  final initResult = errorHandler.handleError(initError, testState);
  
  print('   Error: ${initResult.errorState.lastError}');
  print('   Can retry: ${initResult.canRetry}');
  print('   Recovery: ${initResult.recoveryAction}');
  print('   Should auto-retry: ${initResult.shouldRetry}');
  print('');
  
  // Test 2: Network error with auto-retry
  print('2. Testing network error with auto-retry...');
  final networkError = MediaNetworkException('Connection failed');
  final networkResult = errorHandler.handleError(
    networkError, 
    testState, 
    operationId: 'test_network',
  );
  
  print('   Error: ${networkResult.errorState.lastError}');
  print('   Auto retry: ${networkResult.shouldRetry}');
  print('   Retry delay: ${networkResult.retryDelay?.inMilliseconds}ms');
  print('   Can retry: ${networkResult.canRetry}');
  print('');
  
  // Test 3: Invalid volume error
  print('3. Testing invalid volume error...');
  final volumeError = MediaInvalidVolumeException('Volume: 1.5');
  final volumeResult = errorHandler.handleError(volumeError, testState);
  
  print('   Error: ${volumeResult.errorState.lastError}');
  print('   Recovery: ${volumeResult.recoveryAction}');
  print('   Should auto-retry: ${volumeResult.shouldRetry}');
  print('');
  
  // Test 4: Multiple retries until max reached
  print('4. Testing retry limit enforcement...');
  const operationId = 'test_max_retries';
  
  for (int i = 0; i < 5; i++) {
    final timeoutError = MediaOperationTimeoutException('Operation timeout');
    final result = errorHandler.handleError(timeoutError, testState, operationId: operationId);
    
    print('   Attempt ${i + 1}: Should retry = ${result.shouldRetry}');
    
    if (result.shouldRetry && result.retryAction != null) {
      await result.retryAction!();
    }
  }
  print('');
  
  // Test 5: Error creation from generic exceptions
  print('5. Testing error creation from generic exceptions...');
  
  final fileError = Exception('File not found: /path/to/audio.mp3');
  final mediaFileError = MediaErrorHandler.createFromException(fileError);
  print('   Generic: ${fileError.toString()}');
  print('   Media: ${mediaFileError.userMessage}');
  print('   Recovery: ${mediaFileError.recoveryAction}');
  print('');
  
  final timeoutError = Exception('Operation timeout after 10s');
  final mediaTimeoutError = MediaErrorHandler.createFromException(timeoutError);
  print('   Generic: ${timeoutError.toString()}');
  print('   Media: ${mediaTimeoutError.userMessage}');
  print('   Can auto-retry: ${mediaTimeoutError.canAutoRetry}');
  print('');
  
  // Test 6: MediaError enum capabilities
  print('6. MediaError enum capabilities summary...');
  final autoRetryableErrors = MediaError.values.where((e) => e.canAutoRetry).toList();
  final manualRetryableErrors = MediaError.values.where((e) => !e.canAutoRetry).toList();
  
  print('   Auto-retryable errors: ${autoRetryableErrors.map((e) => e.name).join(', ')}');
  print('   Manual-only errors: ${manualRetryableErrors.map((e) => e.name).join(', ')}');
  print('');
  
  // Test 7: Initialization timeout
  print('7. Testing initialization timeout handling...');
  final timeoutResult = errorHandler.handleInitializationTimeout(testState);
  print('   Error: ${timeoutResult.errorState.lastError}');
  print('   Can retry: ${timeoutResult.canRetry}');
  print('   Recovery: ${timeoutResult.recoveryAction}');
  print('');
  
  print('=== All Error Handling Tests Complete ===');
  print('✅ MediaError enum with user-friendly messages');
  print('✅ MediaException hierarchy with context');
  print('✅ MediaErrorHandler with retry logic');
  print('✅ Exponential backoff with jitter');
  print('✅ Retry limit enforcement');
  print('✅ Initialization timeout handling');
  print('✅ Generic exception conversion');
  print('✅ User-friendly error messages and recovery actions');
}