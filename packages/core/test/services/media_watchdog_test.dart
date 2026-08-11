import 'package:flutter_test/flutter_test.dart';
import 'package:core/core.dart';

void main() {
  group('MediaWatchdog', () {
    late MediaWatchdog watchdog;
    late List<MediaErrorResult> capturedErrors;
    late MediaState testState;

    setUp(() {
      capturedErrors = [];
      testState = MediaState.initial();
      
      watchdog = MediaWatchdog(
        onError: (error) => capturedErrors.add(error),
      );
    });

    tearDown(() {
      watchdog.dispose();
    });

    group('Initialization Monitoring', () {
      test('triggers timeout when initialization takes too long', () async {
        // Given
        expect(capturedErrors, isEmpty);

        // When
        watchdog.startInitializationWatch(testState);
        
        // Wait for timeout (3 seconds + buffer)
        await Future.delayed(Duration(seconds: 4));

        // Then
        expect(capturedErrors, hasLength(1));
        expect(capturedErrors.first.errorState.hasError, isTrue);
        expect(capturedErrors.first.errorState.lastError, contains('Media system not initialized'));
      });

      test('does not trigger timeout when initialization completes in time', () async {
        // Given
        watchdog.startInitializationWatch(testState);

        // When
        await Future.delayed(Duration(seconds: 1));
        watchdog.signalInitializationComplete();
        await Future.delayed(Duration(seconds: 3));

        // Then
        expect(capturedErrors, isEmpty);
      });

      test('updates status correctly during initialization', () {
        // Given
        expect(watchdog.status['isInitialized'], isFalse);
        expect(watchdog.status['hasInitializationTimer'], isFalse);

        // When
        watchdog.startInitializationWatch(testState);

        // Then
        expect(watchdog.status['hasInitializationTimer'], isTrue);
        expect(watchdog.status['isInitialized'], isFalse);

        // When initialization completes
        watchdog.signalInitializationComplete();

        // Then
        expect(watchdog.status['isInitialized'], isTrue);
      });
    });

    group('Operation Monitoring', () {
      test('triggers timeout for long-running operations', () async {
        // Given
        const operation = 'testOperation';

        // When
        watchdog.startOperationWatch(operation, testState);
        
        // Wait for timeout (10 seconds + buffer)
        await Future.delayed(Duration(seconds: 11));

        // Then
        expect(capturedErrors, hasLength(1));
        expect(capturedErrors.first.errorState.hasError, isTrue);
        expect(capturedErrors.first.errorState.lastError, contains('Operation timed out'));
      });

      test('does not trigger timeout when operation completes in time', () async {
        // Given
        const operation = 'testOperation';
        watchdog.startOperationWatch(operation, testState);

        // When
        await Future.delayed(Duration(seconds: 2));
        watchdog.signalOperationComplete(operation);
        await Future.delayed(Duration(seconds: 9));

        // Then
        expect(capturedErrors, isEmpty);
      });

      test('tracks current operation correctly', () {
        // Given
        const operation = 'testOperation';
        expect(watchdog.status['currentOperation'], isNull);

        // When
        watchdog.startOperationWatch(operation, testState);

        // Then
        expect(watchdog.status['currentOperation'], equals(operation));

        // When operation completes
        watchdog.signalOperationComplete(operation);

        // Then
        expect(watchdog.status['currentOperation'], isNull);
      });
    });

    group('Heartbeat Monitoring', () {
      test('updates heartbeat correctly', () {
        // Given
        final initialHeartbeat = watchdog.status['lastHeartbeat'];

        // When
        watchdog.updateHeartbeat();

        // Then
        final updatedHeartbeat = watchdog.status['lastHeartbeat'];
        expect(updatedHeartbeat, isNotNull);
        expect(updatedHeartbeat, isNot(equals(initialHeartbeat)));
      });

      test('reports healthy status when heartbeat is recent', () {
        // Given
        watchdog.signalInitializationComplete();
        watchdog.updateHeartbeat();

        // Then
        expect(watchdog.isHealthy, isTrue);
      });

      test('reports unhealthy status when heartbeat is stale', () async {
        // Given
        watchdog.signalInitializationComplete();
        watchdog.updateHeartbeat();

        // When - wait for heartbeat to become stale
        await Future.delayed(Duration(seconds: 6));

        // Then
        expect(watchdog.isHealthy, isFalse);
      });

      test('reports unhealthy when not initialized', () {
        // Given - watchdog not initialized
        watchdog.updateHeartbeat();

        // Then
        expect(watchdog.isHealthy, isFalse);
      });
    });

    group('Status Reporting', () {
      test('provides comprehensive status information', () {
        // Given
        const operation = 'testOperation';
        
        // When
        watchdog.startInitializationWatch(testState);
        watchdog.startOperationWatch(operation, testState);
        watchdog.updateHeartbeat();

        // Then
        final status = watchdog.status;
        expect(status['isInitialized'], isFalse);
        expect(status['currentOperation'], equals(operation));
        expect(status['lastHeartbeat'], isNotNull);
        expect(status['isHealthy'], isFalse); // Not initialized yet
        expect(status['hasInitializationTimer'], isTrue);
        expect(status['hasOperationTimer'], isTrue);
        expect(status['hasHeartbeatTimer'], isTrue);
      });
    });

    group('Cleanup', () {
      test('stops all monitoring when stopped', () {
        // Given
        watchdog.startInitializationWatch(testState);
        watchdog.startOperationWatch('test', testState);
        
        expect(watchdog.status['hasInitializationTimer'], isTrue);
        expect(watchdog.status['hasOperationTimer'], isTrue);

        // When
        watchdog.stop();

        // Then
        expect(watchdog.status['hasInitializationTimer'], isFalse);
        expect(watchdog.status['hasOperationTimer'], isFalse);
        expect(watchdog.status['hasHeartbeatTimer'], isFalse);
      });

      test('cleans up resources on dispose', () {
        // Given
        watchdog.startInitializationWatch(testState);
        watchdog.updateHeartbeat();

        // When
        watchdog.dispose();

        // Then
        expect(watchdog.status['hasInitializationTimer'], isFalse);
        expect(watchdog.status['hasHeartbeatTimer'], isFalse);
      });
    });
  });

  group('WatchdogSupport Mixin', () {
    late TestClassWithWatchdog testClass;
    late List<MediaErrorResult> capturedErrors;

    setUp(() {
      capturedErrors = [];
      testClass = TestClassWithWatchdog();
      testClass.initializeWatchdog((error) => capturedErrors.add(error));
    });

    tearDown(() {
      testClass.disposeWatchdog();
    });

    test('initializes watchdog correctly', () {
      expect(testClass.watchdog, isNotNull);
    });

    test('signals operations correctly', () {
      // Given
      const operation = 'testOperation';
      final state = MediaState.initial();

      // When
      testClass.signalOperationStart(operation, state);

      // Then
      expect(testClass.watchdog!.status['currentOperation'], equals(operation));

      // When
      testClass.signalOperationComplete(operation);

      // Then
      expect(testClass.watchdog!.status['currentOperation'], isNull);
    });

    test('signals initialization correctly', () {
      // Given
      expect(testClass.watchdog!.status['isInitialized'], isFalse);

      // When
      testClass.signalInitializationComplete();

      // Then
      expect(testClass.watchdog!.status['isInitialized'], isTrue);
    });

    test('updates heartbeat correctly', () {
      // Given
      final initialHeartbeat = testClass.watchdog!.status['lastHeartbeat'];

      // When
      testClass.updateHeartbeat();

      // Then
      final updatedHeartbeat = testClass.watchdog!.status['lastHeartbeat'];
      expect(updatedHeartbeat, isNot(equals(initialHeartbeat)));
    });

    test('disposes watchdog correctly', () {
      // Given
      testClass.updateHeartbeat();
      expect(testClass.watchdog, isNotNull);

      // When
      testClass.disposeWatchdog();

      // Then
      expect(testClass.watchdog, isNull);
    });
  });
}

/// Test class that uses WatchdogSupport mixin
class TestClassWithWatchdog with WatchdogSupport {
  // Test implementation
}