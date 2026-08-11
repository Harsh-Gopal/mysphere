/// Demo showing comprehensive error handling and recovery mechanisms
/// This demonstrates the implementation of task 7 requirements

import 'dart:async';
import 'package:core/core.dart';

void main() async {
  print('=== Media Error Handling Demo ===\n');
  
  // Initialize error handler
  final errorHandler = MediaErrorHandler();
  final testState = MediaState.initial();
  
  // Demo 1: Initialization failure with manual retry
  print('1. Testing initialization failure...');
  final initError = MediaInitializationException('Player failed to start');
  final initResult = errorHandler.handleError(initError, testState);
  
  print('   Error: ${initResult.errorState.lastError}');
  print('   Can retry: ${initResult.canRetry}');
  print('   Recovery: ${initResult.recoveryAction}');
  print('');
  
  // Demo 2: Network error with automatic retry
  print('2. Testing network error with auto-retry...');
  final networkError = MediaNetworkException('Connection failed');
  final networkResult = errorHandler.handleError(
    networkError, 
    testState, 
    operationId: 'demo_network',
  );
  
  print('   Error: ${networkResult.errorState.lastError}');
  print('   Auto retry: ${networkResult.shouldRetry}');
  print('   Retry delay: ${networkResult.retryDelay?.inMilliseconds}ms');
  print('');
  
  // Demo 3: Invalid volume error
  print('3. Testing invalid volume error...');
  final volumeError = MediaInvalidVolumeException('Volume: 1.5');
  final volumeResult = errorHandler.handleError(volumeError, testState);
  
  print('   Error: ${volumeResult.errorState.lastError}');
  print('   Recovery: ${volumeResult.recoveryAction}');
  print('');
  
  // Demo 4: Watchdog timeout simulation
  print('4. Testing watchdog initialization timeout...');
  final watchdog = MediaWatchdog(
    onError: (errorResult) {
      print('   Watchdog triggered!');
      print('   Error: ${errorResult.errorState.lastError}');
      print('   Can retry: ${errorResult.canRetry}');
    },
  );
  
  watchdog.startInitializationWatch(testState);
  print('   Waiting for timeout (3 seconds)...');
  
  // Wait for timeout
  await Future.delayed(Duration(seconds: 4));
  watchdog.dispose();
  
  // Demo 5: Error creation from generic exceptions
  print('\n5. Testing error creation from generic exceptions...');
  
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
  
  // Demo 6: MediaError enum capabilities
  print('6. MediaError enum capabilities...');
  for (final error in MediaError.values) {
    print('   ${error.name}:');
    print('     Message: ${error.message}');
    print('     Recovery: ${error.recoveryAction}');
    print('     Auto-retry: ${error.canAutoRetry} (max: ${error.maxRetries})');
    print('');
  }
  
  print('=== Demo Complete ===');
}

/// Example of how to integrate error handling in a repository
class ExampleMediaRepository with WatchdogSupport {
  final MediaErrorHandler _errorHandler = MediaErrorHandler();
  final StreamController<MediaState> _stateController = 
      StreamController<MediaState>.broadcast();
  
  Stream<MediaState> get mediaStateStream => _stateController.stream;
  
  void initialize() {
    // Initialize watchdog
    initializeWatchdog(_handleWatchdogError);
    
    // Start initialization monitoring
    watchdog?.startInitializationWatch(MediaState.loading());
    
    // Simulate initialization
    Timer(Duration(seconds: 1), () {
      signalInitializationComplete();
      _stateController.add(MediaState.initial());
    });
  }
  
  Future<void> playTrack(String trackId) async {
    try {
      final currentState = MediaState.initial();
      signalOperationStart('playTrack', currentState);
      
      // Simulate potential failure
      if (trackId == 'invalid') {
        throw Exception('File not found: $trackId');
      }
      
      // Simulate successful operation
      await Future.delayed(Duration(milliseconds: 500));
      
      signalOperationComplete('playTrack');
      updateHeartbeat();
      
      _stateController.add(currentState.copyWith(
        playbackState: PlaybackState.playing,
      ));
      
    } catch (e) {
      final error = MediaErrorHandler.createFromException(
        e is Exception ? e : Exception(e.toString()),
        context: {'operation': 'playTrack', 'trackId': trackId},
      );
      
      final errorResult = _errorHandler.handleError(
        error, 
        MediaState.initial(),
        operationId: 'playTrack_$trackId',
      );
      
      _stateController.add(errorResult.errorState);
      
      // Handle automatic retry if requested
      if (errorResult.shouldRetry && errorResult.retryAction != null) {
        errorResult.retryAction!().then((_) {
          // Retry the operation
          playTrack(trackId);
        }).catchError((e) {
          print('Automatic retry failed: $e');
        });
      }
    }
  }
  
  void _handleWatchdogError(MediaErrorResult errorResult) {
    print('Watchdog error in repository: ${errorResult.errorState.lastError}');
    _stateController.add(errorResult.errorState);
  }
  
  void dispose() {
    _stateController.close();
    disposeWatchdog();
  }
}