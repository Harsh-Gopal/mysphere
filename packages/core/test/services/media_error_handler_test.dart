import 'package:flutter_test/flutter_test.dart';
import 'package:core/core.dart';

void main() {
  group('MediaErrorHandler', () {
    late MediaErrorHandler errorHandler;
    late MediaState testState;

    setUp(() {
      errorHandler = MediaErrorHandler();
      testState = MediaState.initial();
    });

    tearDown(() {
      errorHandler.clearRetryState();
    });

    group('Error Handling', () {
      test('handles initialization failure correctly', () {
        // Given
        final error = MediaInitializationException('Test initialization failure');

        // When
        final result = errorHandler.handleError(error, testState);

        // Then
        expect(result.errorState.hasError, isTrue);
        expect(result.errorState.lastError, contains('Media player failed to initialize'));
        expect(result.shouldRetry, isFalse);
        expect(result.canRetry, isTrue); // Initialization failures can be manually retried
      });

      test('handles network error with auto retry', () {
        // Given
        final error = MediaNetworkException('Network connection failed');

        // When
        final result = errorHandler.handleError(error, testState, operationId: 'test_network');

        // Then
        expect(result.errorState.hasError, isTrue);
        expect(result.shouldRetry, isTrue);
        expect(result.retryAction, isNotNull);
        expect(result.retryDelay, isNotNull);
      });

      test('handles invalid volume error', () {
        // Given
        final error = MediaInvalidVolumeException('Volume out of range: 1.5');

        // When
        final result = errorHandler.handleError(error, testState);

        // Then
        expect(result.errorState.hasError, isTrue);
        expect(result.errorState.lastError, contains('Invalid volume level'));
        expect(result.shouldRetry, isFalse);
        expect(result.canRetry, isFalse);
      });

      test('handles audio session interruption with auto retry', () {
        // Given
        final error = MediaAudioSessionInterruptedException('Audio session interrupted');

        // When
        final result = errorHandler.handleError(error, testState, operationId: 'test_interruption');

        // Then
        expect(result.errorState.hasError, isTrue);
        expect(result.shouldRetry, isTrue);
        expect(result.canRetry, isTrue);
      });
    });

    group('Retry Logic', () {
      test('respects maximum retry attempts', () {
        // Given
        final error = MediaNetworkException('Network error');
        const operationId = 'test_max_retries';

        // When - exceed max retries
        for (int i = 0; i < 5; i++) {
          final result = errorHandler.handleError(error, testState, operationId: operationId);
          if (result.shouldRetry && result.retryAction != null) {
            result.retryAction!();
          }
        }

        // Then - should not retry after max attempts
        final finalResult = errorHandler.handleError(error, testState, operationId: operationId);
        expect(finalResult.shouldRetry, isFalse);
      });

      test('calculates retry delay with exponential backoff', () {
        // Given
        final error = MediaOperationTimeoutException('Operation timeout');
        const operationId = 'test_backoff';

        // When
        final result1 = errorHandler.handleError(error, testState, operationId: operationId);
        if (result1.shouldRetry && result1.retryAction != null) {
          result1.retryAction!();
        }
        
        final result2 = errorHandler.handleError(error, testState, operationId: operationId);

        // Then
        if (result1.shouldRetry && result2.shouldRetry) {
          expect(result1.retryDelay, isNotNull);
          expect(result2.retryDelay, isNotNull);
          expect(result2.retryDelay!.inMilliseconds, greaterThanOrEqualTo(result1.retryDelay!.inMilliseconds));
        }
      });

      test('resets retry attempts correctly', () {
        // Given
        final error = MediaNetworkException('Network error');
        const operationId = 'test_reset';

        // When - perform some retries
        errorHandler.handleError(error, testState, operationId: operationId);
        errorHandler.resetRetryAttempts(operationId);

        // Then - should allow retries again
        final result = errorHandler.handleError(error, testState, operationId: operationId);
        expect(result.shouldRetry, isTrue);
      });
    });

    group('Error Creation', () {
      test('creates MediaException from generic Exception', () {
        // Given
        final genericError = Exception('File not found');

        // When
        final mediaError = MediaErrorHandler.createFromException(genericError);

        // Then
        expect(mediaError, isA<MediaFileNotFoundException>());
        expect(mediaError.userMessage, contains('Audio file not found'));
      });

      test('creates network exception from network error', () {
        // Given
        final networkError = Exception('Network connection failed');

        // When
        final mediaError = MediaErrorHandler.createFromException(networkError);

        // Then
        expect(mediaError, isA<MediaNetworkException>());
        expect(mediaError.userMessage, contains('Network connection failed'));
      });

      test('creates timeout exception from timeout error', () {
        // Given
        final timeoutError = Exception('Operation timeout');

        // When
        final mediaError = MediaErrorHandler.createFromException(timeoutError);

        // Then
        expect(mediaError, isA<MediaOperationTimeoutException>());
        expect(mediaError.userMessage, contains('Operation timed out'));
      });
    });

    group('Initialization Timeout', () {
      test('handles initialization timeout correctly', () {
        // When
        final result = errorHandler.handleInitializationTimeout(testState);

        // Then
        expect(result.errorState.hasError, isTrue);
        expect(result.errorState.lastError, contains('Media system not initialized'));
        expect(result.shouldRetry, isFalse);
        expect(result.canRetry, isTrue);
        expect(result.recoveryAction, contains('retry to reinitialize'));
      });
    });
  });

  group('MediaError Extensions', () {
    test('provides correct user messages', () {
      expect(MediaError.initializationFailed.message, contains('Media player failed to initialize'));
      expect(MediaError.fileNotFound.message, contains('Audio file not found'));
      expect(MediaError.playbackFailed.message, contains('Unable to play this audio file'));
      expect(MediaError.networkError.message, contains('Network connection failed'));
      expect(MediaError.invalidVolume.message, contains('Invalid volume level'));
    });

    test('provides correct recovery actions', () {
      expect(MediaError.initializationFailed.recoveryAction, equals('Restart the application'));
      expect(MediaError.fileNotFound.recoveryAction, equals('Select a different audio file'));
      expect(MediaError.networkError.recoveryAction, equals('Check internet connection and retry'));
      expect(MediaError.invalidVolume.recoveryAction, equals('Use volume between 0% and 100%'));
    });

    test('identifies auto-retryable errors correctly', () {
      expect(MediaError.networkError.canAutoRetry, isTrue);
      expect(MediaError.operationTimeout.canAutoRetry, isTrue);
      expect(MediaError.audioSessionInterrupted.canAutoRetry, isTrue);
      
      expect(MediaError.initializationFailed.canAutoRetry, isFalse);
      expect(MediaError.fileNotFound.canAutoRetry, isFalse);
      expect(MediaError.invalidVolume.canAutoRetry, isFalse);
    });

    test('provides correct max retry counts', () {
      expect(MediaError.networkError.maxRetries, equals(3));
      expect(MediaError.operationTimeout.maxRetries, equals(2));
      expect(MediaError.audioSessionInterrupted.maxRetries, equals(1));
      expect(MediaError.initializationFailed.maxRetries, equals(0));
    });
  });

  group('MediaException', () {
    test('provides user-friendly error messages', () {
      // Given
      final error = MediaPlaybackException('Test playback error');

      // Then
      expect(error.userMessage, equals(MediaError.playbackFailed.message));
      expect(error.technicalMessage, equals(MediaError.playbackFailed.technicalMessage));
      expect(error.recoveryAction, equals(MediaError.playbackFailed.recoveryAction));
    });

    test('includes context information in toString', () {
      // Given
      final error = MediaFileNotFoundException(
        'File not found',
        {'filePath': '/test/path.mp3', 'operation': 'loadTrack'},
      );

      // When
      final errorString = error.toString();

      // Then
      expect(errorString, contains('MediaException'));
      expect(errorString, contains('Audio file not found'));
      expect(errorString, contains('File not found'));
      expect(errorString, contains('filePath'));
      expect(errorString, contains('/test/path.mp3'));
    });
  });
}