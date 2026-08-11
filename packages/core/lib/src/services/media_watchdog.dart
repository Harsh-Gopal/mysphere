import 'dart:async';

import 'package:core/src/exceptions/media_exceptions.dart';
import 'package:core/src/models/media_state.dart';
import 'package:core/src/services/media_error_handler.dart';
import 'package:core/src/utils/logger.dart';

/// Watchdog timer service for monitoring media system initialization
/// and detecting failures that require user intervention
class MediaWatchdog {
  static const Duration _initializationTimeout = Duration(seconds: 3);
  static const Duration _operationTimeout = Duration(seconds: 10);
  static const Duration _heartbeatInterval = Duration(seconds: 1);

  Timer? _initializationTimer;
  Timer? _operationTimer;
  Timer? _heartbeatTimer;
  
  final MediaErrorHandler _errorHandler;
  final void Function(MediaErrorResult) _onError;
  
  DateTime? _lastHeartbeat;
  bool _isInitialized = false;
  String? _currentOperation;

  MediaWatchdog({
    required void Function(MediaErrorResult) onError,
    MediaErrorHandler? errorHandler,
  }) : _onError = onError,
       _errorHandler = errorHandler ?? MediaErrorHandler();

  /// Start monitoring initialization process
  void startInitializationWatch(MediaState currentState) {
    AppLogger.info('Starting initialization watchdog');

    _clearTimers();
    _isInitialized = false;
    _lastHeartbeat = DateTime.now();

    // Start initialization timeout
    _initializationTimer = Timer(_initializationTimeout, () {
      if (!_isInitialized) {
        AppLogger.error('Initialization watchdog timeout triggered');
        _handleInitializationTimeout(currentState);
      }
    });

    // Start heartbeat monitoring
    _startHeartbeatMonitoring();
  }

  /// Start monitoring a specific operation
  void startOperationWatch(String operation, MediaState currentState) {
    AppLogger.info('Starting operation watchdog: $operation');

    _currentOperation = operation;
    _operationTimer?.cancel();

    _operationTimer = Timer(_operationTimeout, () {
      AppLogger.error('Operation watchdog timeout: $operation');
      _handleOperationTimeout(operation, currentState);
    });
  }

  /// Signal that initialization completed successfully
  void signalInitializationComplete() {
    AppLogger.info('Initialization completed, stopping watchdog');
    
    _isInitialized = true;
    _initializationTimer?.cancel();
    _initializationTimer = null;
    
    // Keep heartbeat monitoring for ongoing health checks
    _updateHeartbeat();
  }

  /// Signal that an operation completed successfully
  void signalOperationComplete(String operation) {
    if (_currentOperation == operation) {
      AppLogger.info('Operation completed: $operation');
      
      _operationTimer?.cancel();
      _operationTimer = null;
      _currentOperation = null;
      
      _updateHeartbeat();
    }
  }

  /// Update heartbeat to signal system is alive
  void updateHeartbeat() {
    _updateHeartbeat();
  }

  /// Stop all watchdog monitoring
  void stop() {
    AppLogger.info('Stopping media watchdog');
    _clearTimers();
  }

  /// Check if the system appears to be healthy
  bool get isHealthy {
    if (!_isInitialized) return false;
    
    final now = DateTime.now();
    final lastHeartbeat = _lastHeartbeat;
    
    if (lastHeartbeat == null) return false;
    
    // Consider unhealthy if no heartbeat for more than 5 seconds
    return now.difference(lastHeartbeat) < Duration(seconds: 5);
  }

  /// Get current watchdog status for debugging
  Map<String, dynamic> get status => {
    'isInitialized': _isInitialized,
    'currentOperation': _currentOperation,
    'lastHeartbeat': _lastHeartbeat?.toIso8601String(),
    'isHealthy': isHealthy,
    'hasInitializationTimer': _initializationTimer != null,
    'hasOperationTimer': _operationTimer != null,
    'hasHeartbeatTimer': _heartbeatTimer != null,
  };

  void _startHeartbeatMonitoring() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(_heartbeatInterval, (timer) {
      _checkHeartbeat();
    });
  }

  void _updateHeartbeat() {
    _lastHeartbeat = DateTime.now();
  }

  void _checkHeartbeat() {
    if (!isHealthy && _isInitialized) {
      AppLogger.warning('Media system appears unhealthy');
    }
  }

  void _handleInitializationTimeout(MediaState currentState) {
    final errorResult = _errorHandler.handleInitializationTimeout(currentState);
    _onError(errorResult);
  }

  void _handleOperationTimeout(String operation, MediaState currentState) {
    final error = MediaOperationTimeoutException(
      'Operation timed out: $operation',
      {'operation': operation, 'timeout': _operationTimeout.inSeconds},
    );

    final errorResult = _errorHandler.handleError(
      error, 
      currentState, 
      operationId: 'operation_timeout_$operation',
    );
    
    _onError(errorResult);
  }

  void _clearTimers() {
    _initializationTimer?.cancel();
    _initializationTimer = null;
    
    _operationTimer?.cancel();
    _operationTimer = null;
    
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
  }

  void dispose() {
    AppLogger.info('Disposing media watchdog');
    _clearTimers();
  }
}

/// Extension to add watchdog support to existing services
mixin WatchdogSupport {
  MediaWatchdog? _watchdog;

  /// Initialize watchdog monitoring
  void initializeWatchdog(void Function(MediaErrorResult) onError) {
    _watchdog = MediaWatchdog(onError: onError);
  }

  /// Get the watchdog instance
  MediaWatchdog? get watchdog => _watchdog;

  /// Signal that an operation started
  void signalOperationStart(String operation, MediaState currentState) {
    _watchdog?.startOperationWatch(operation, currentState);
  }

  /// Signal that an operation completed
  void signalOperationComplete(String operation) {
    _watchdog?.signalOperationComplete(operation);
  }

  /// Signal that initialization completed
  void signalInitializationComplete() {
    _watchdog?.signalInitializationComplete();
  }

  /// Update system heartbeat
  void updateHeartbeat() {
    _watchdog?.updateHeartbeat();
  }

  /// Dispose watchdog resources
  void disposeWatchdog() {
    _watchdog?.dispose();
    _watchdog = null;
  }
}