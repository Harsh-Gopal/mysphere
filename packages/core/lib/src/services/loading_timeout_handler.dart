import 'dart:async';
import '../models/media_state.dart';
import '../services/media_error_handler.dart';
import '../exceptions/media_exceptions.dart';
import '../utils/logger.dart';

class LoadingTimeoutHandler {
  static const Duration maxLoadingTime = Duration(milliseconds: 500);
  static const Duration watchdogTimeout = Duration(seconds: 3);
  
  Timer? _loadingTimer;
  Timer? _watchdogTimer;
  final StreamController<MediaState> _stateController;
  final MediaErrorHandler _errorHandler;
  MediaState _currentState;
  
  LoadingTimeoutHandler(
    this._stateController, 
    this._currentState, {
    MediaErrorHandler? errorHandler,
  }) : _errorHandler = errorHandler ?? MediaErrorHandler();
  
  /// Start loading timeout handlers
  void startLoading() {
    _clearTimers();
    
    AppLogger.info('Starting loading timeout handlers');

    
    // 500ms fallback timer
    _loadingTimer = Timer(maxLoadingTime, () {
      if (_currentState.isLoading) {
        AppLogger.warning('Loading timeout reached (500ms), emitting fallback state');
        _emitFallbackState();
      }
    });
    
    // 3 second watchdog timer for initialization failures
    _watchdogTimer = Timer(watchdogTimeout, () {
      if (!_currentState.isInitialized) {
        AppLogger.error('Watchdog timeout reached (3s), handling initialization failure');
        _handleInitializationTimeout();
      }
    });
  }
  
  /// Stop all timers
  void stopLoading() {
    _clearTimers();
  }
  
  /// Update current state reference
  void updateCurrentState(MediaState state) {
    _currentState = state;
    
    // If we're no longer loading or we're initialized, clear timers
    if (!state.isLoading || state.isInitialized) {
      _clearTimers();
    }
  }
  
  void _clearTimers() {
    _loadingTimer?.cancel();
    _loadingTimer = null;
    _watchdogTimer?.cancel();
    _watchdogTimer = null;
  }
  
  /// Handle initialization timeout using error handler
  void _handleInitializationTimeout() {
    final errorResult = _errorHandler.handleInitializationTimeout(_currentState);
    _currentState = errorResult.errorState;
    _stateController.add(errorResult.errorState);
    
    AppLogger.error('Initialization timeout handled');
  }
  
  void _emitFallbackState() {
    AppLogger.info('Emitting fallback state due to loading timeout');
    
    final fallbackState = _currentState.copyWith(
      playbackState: PlaybackState.idle,
      isInitialized: true,
      lastError: null,
    );
    _currentState = fallbackState;
    _stateController.add(fallbackState);
  }
  
  /// Handle a media error using the error handler
  void handleError(MediaException error, {String? operationId}) {
    final errorResult = _errorHandler.handleError(error, _currentState, operationId: operationId);
    _currentState = errorResult.errorState;
    _stateController.add(errorResult.errorState);
    
    // If automatic retry is requested, perform it
    if (errorResult.shouldRetry && errorResult.retryAction != null) {
      _performAutomaticRetry(errorResult);
    }
  }
  
  /// Perform automatic retry with delay
  Future<void> _performAutomaticRetry(MediaErrorResult errorResult) async {
    if (errorResult.retryDelay != null && errorResult.retryAction != null) {
      AppLogger.info('Performing automatic retry');
      
      await Future.delayed(errorResult.retryDelay!);
      
      try {
        await errorResult.retryAction!();
      } catch (e) {
        AppLogger.error('Automatic retry failed', e);
        // The retry failed, error will be handled by the calling code
      }
    }
  }
  
  /// Manually retry initialization (called from UI)
  Future<void> retryInitialization() async {
    AppLogger.info('Manual retry initialization requested');
    
    _errorHandler.resetRetryAttempts('initialization');
    
    // Clear error state and restart loading
    _currentState = _currentState.copyWith(
      lastError: null,
      playbackState: PlaybackState.loading,
      isInitialized: false,
    );
    _stateController.add(_currentState);
    
    // Restart timeout handlers
    startLoading();
  }
  
  void dispose() {
    _clearTimers();
  }
}