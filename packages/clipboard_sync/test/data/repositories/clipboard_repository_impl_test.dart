import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';
import 'package:clipboard_sync/src/domain/entities/clipboard_content.dart';
import 'package:clipboard_sync/src/data/repositories/clipboard_repository_impl.dart';
import 'package:clipboard_sync/src/data/datasources/local_clipboard_datasource.dart';
import 'package:clipboard_sync/src/data/datasources/remote_clipboard_datasource.dart';

import 'clipboard_repository_impl_test.mocks.dart';

@GenerateMocks([LocalClipboardDataSource, RemoteClipboardDataSource])
void main() {
  late ClipboardRepositoryImpl repository;
  late MockLocalClipboardDataSource mockLocalDataSource;
  late MockRemoteClipboardDataSource mockRemoteDataSource;

  setUp(() {
    mockLocalDataSource = MockLocalClipboardDataSource();
    mockRemoteDataSource = MockRemoteClipboardDataSource();
    repository = ClipboardRepositoryImpl(
      localDataSource: mockLocalDataSource,
      remoteDataSource: mockRemoteDataSource,
    );
  });

  tearDown(() {
    repository.dispose();
  });

  group('ClipboardRepositoryImpl', () {
    final testContent = ClipboardContent(
      id: 'test-id',
      deviceId: 'test-device',
      type: ClipboardContentType.text,
      content: 'Test content',
      timestamp: DateTime.now(),
    );

    group('getCurrentClipboard', () {
      test('should return current clipboard from local data source', () async {
        // Arrange
        when(mockLocalDataSource.getCurrentClipboard())
            .thenAnswer((_) async => testContent);

        // Act
        final result = await repository.getCurrentClipboard();

        // Assert
        expect(result, equals(testContent));
        verify(mockLocalDataSource.getCurrentClipboard()).called(1);
      });

      test('should return null when local data source returns null', () async {
        // Arrange
        when(mockLocalDataSource.getCurrentClipboard())
            .thenAnswer((_) async => null);

        // Act
        final result = await repository.getCurrentClipboard();

        // Assert
        expect(result, isNull);
      });
    });

    group('setClipboard', () {
      test('should set clipboard on local data source', () async {
        // Arrange
        when(mockLocalDataSource.setClipboard(testContent))
            .thenAnswer((_) async {});

        // Act
        await repository.setClipboard(testContent);

        // Assert
        verify(mockLocalDataSource.setClipboard(testContent)).called(1);
      });
    });

    group('syncClipboard', () {
      test('should sync clipboard via remote data source', () async {
        // Arrange
        when(mockRemoteDataSource.syncClipboard(testContent))
            .thenAnswer((_) async {});

        // Act
        await repository.syncClipboard(testContent);

        // Assert
        verify(mockRemoteDataSource.syncClipboard(testContent)).called(1);
      });
    });

    group('getClipboardHistory', () {
      test('should return history from remote data source', () async {
        // Arrange
        final history = [testContent];
        when(mockRemoteDataSource.getClipboardHistory(limit: 10))
            .thenAnswer((_) async => history);

        // Act
        final result = await repository.getClipboardHistory();

        // Assert
        expect(result, equals(history));
        verify(mockRemoteDataSource.getClipboardHistory(limit: 10)).called(1);
      });

      test('should pass custom limit to remote data source', () async {
        // Arrange
        when(mockRemoteDataSource.getClipboardHistory(limit: 5))
            .thenAnswer((_) async => []);

        // Act
        await repository.getClipboardHistory(limit: 5);

        // Assert
        verify(mockRemoteDataSource.getClipboardHistory(limit: 5)).called(1);
      });
    });

    group('startMonitoring', () {
      test('should start monitoring on both data sources', () async {
        // Arrange
        final localController = StreamController<ClipboardContent>();
        final remoteController = StreamController<ClipboardContent>();
        
        when(mockLocalDataSource.startMonitoring())
            .thenAnswer((_) async {});
        when(mockLocalDataSource.clipboardStream)
            .thenAnswer((_) => localController.stream);
        when(mockRemoteDataSource.remoteClipboardStream)
            .thenAnswer((_) => remoteController.stream);

        // Act
        await repository.startMonitoring();

        // Assert
        verify(mockLocalDataSource.startMonitoring()).called(1);
      });

      test('should not start monitoring if already monitoring', () async {
        // Arrange
        final localController = StreamController<ClipboardContent>();
        final remoteController = StreamController<ClipboardContent>();
        
        when(mockLocalDataSource.startMonitoring())
            .thenAnswer((_) async {});
        when(mockLocalDataSource.clipboardStream)
            .thenAnswer((_) => localController.stream);
        when(mockRemoteDataSource.remoteClipboardStream)
            .thenAnswer((_) => remoteController.stream);

        // Act
        await repository.startMonitoring();
        await repository.startMonitoring(); // Second call

        // Assert
        verify(mockLocalDataSource.startMonitoring()).called(1); // Only once
      });
    });

    group('stopMonitoring', () {
      test('should stop monitoring', () async {
        // Arrange
        final localController = StreamController<ClipboardContent>();
        final remoteController = StreamController<ClipboardContent>();
        
        when(mockLocalDataSource.startMonitoring())
            .thenAnswer((_) async {});
        when(mockLocalDataSource.stopMonitoring())
            .thenAnswer((_) async {});
        when(mockLocalDataSource.clipboardStream)
            .thenAnswer((_) => localController.stream);
        when(mockRemoteDataSource.remoteClipboardStream)
            .thenAnswer((_) => remoteController.stream);

        // Start monitoring first
        await repository.startMonitoring();

        // Act
        await repository.stopMonitoring();

        // Assert
        verify(mockLocalDataSource.stopMonitoring()).called(1);
      });
    });

    group('clipboardStream', () {
      test('should combine local and remote streams', () async {
        // Arrange
        final localController = StreamController<ClipboardContent>();
        final remoteController = StreamController<ClipboardContent>();
        
        when(mockLocalDataSource.startMonitoring())
            .thenAnswer((_) async {});
        when(mockLocalDataSource.clipboardStream)
            .thenAnswer((_) => localController.stream);
        when(mockRemoteDataSource.remoteClipboardStream)
            .thenAnswer((_) => remoteController.stream);
        when(mockRemoteDataSource.syncClipboard(any))
            .thenAnswer((_) async {});
        when(mockLocalDataSource.setClipboard(any))
            .thenAnswer((_) async {});

        final receivedEvents = <ClipboardContent>[];
        
        // Act
        await repository.startMonitoring();
        repository.clipboardStream.listen(receivedEvents.add);
        
        localController.add(testContent);
        await Future.delayed(const Duration(milliseconds: 10));
        
        final remoteContent = testContent.copyWith(id: 'remote-id');
        remoteController.add(remoteContent);
        await Future.delayed(const Duration(milliseconds: 10));

        // Assert
        expect(receivedEvents, hasLength(2));
        expect(receivedEvents[0], equals(testContent));
        expect(receivedEvents[1], equals(remoteContent));
        
        // Cleanup
        await localController.close();
        await remoteController.close();
      });
    });
  });
}