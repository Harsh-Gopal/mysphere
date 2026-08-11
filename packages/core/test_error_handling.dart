/// Simple test to verify error handling implementation
import 'package:core/core.dart';

void main() {
  print('Testing MediaError enum...');
  
  // Test MediaError enum
  final initError = MediaError.initializationFailed;
  print('Init error message: ${initError.message}');
  print('Init error recovery: ${initError.recoveryAction}');
  print('Init error can auto retry: ${initError.canAutoRetry}');
  print('');
  
  // Test MediaException creation
  final exception = MediaInitializationException('Test failure');
  print('Exception user message: ${exception.userMessage}');
  print('Exception technical message: ${exception.technicalMessage}');
  print('Exception can auto retry: ${exception.canAutoRetry}');
  print('');
  
  // Test error handler
  final errorHandler = MediaErrorHandler();
  final testState = MediaState.initial();
  
  final result = errorHandler.handleError(exception, testState);
  print('Error result - should retry: ${result.shouldRetry}');
  print('Error result - can retry: ${result.canRetry}');
  print('Error result - error state has error: ${result.errorState.hasError}');
  print('');
  
  print('Error handling implementation complete!');
}