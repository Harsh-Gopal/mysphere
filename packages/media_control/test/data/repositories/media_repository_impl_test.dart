import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';
import 'package:core/core.dart' as core;
import 'package:media_control/src/data/repositories/media_repository_impl.dart';
import 'package:media_control/src/data/datasources/local_media_datasource.dart';
import 'package:media_control/src/data/datasources/remote_media_datasource.dart';

import 'media_repository_impl_test.mocks.dart';

@GenerateMocks([LocalMediaDataSource, RemoteMediaDataSource])
void main() {
  late MediaRepositoryImpl repository;
  late MockLocalMediaDataSource mockLocalDataSource;
  late MockRemoteMediaDataSource mockRemoteDataSource;

  setUp(() {
    mockLocalDataSource = MockLocalMediaDataSource();
    mockRemoteDataSource = MockRemoteMediaDataSource();
    repository = MediaRepositoryImpl(
      localDataSource: mockLocalDataSource,
      remoteDataSource: mockRemoteDataSource,
    );
  });

  tearDown(() {
    repository.dispose();
  });

  group('MediaRepositoryImpl', () {
    final testMediaState = core.MediaState.initial().copyWith(
      playbackState: core.PlaybackState.playing,
      volume: 0.7,
      currentTrack: const core.MediaTrack(
        id: 'test-track',
        title: 'Test Track',
        artist: 'Test Artist',
        duration: Duration(minutes: 3),
      ),
      position: const Duration(minutes: 1),
      duration: const Duration(minutes: 3),
    );

    group('getCurrentMediaState', () {
      test('should return current media state from local data source', () async {
        // Arrange
        when(mockLocalDataSource.getCurrentMediaState())
            .thenAnswer((_) async => testMediaState);

        // Act
        final result = await repository.getCurrentMediaState();

        // Assert
        expect(result, equals(testMediaState));
        verify(mockLocalDataSource.getCurrentMediaState()).called(1);
      });

      test('should propagate error from local data source', () async {
        // Arrange
        when(mockLocalDataSource.getCurrentMediaState())
            .thenThrow(Exception('Failed to get state'));

        // Act & Assert
        expect(
          () => repository.getCurrentMediaState(),
          throwsException,
        );
      });
    });

    group('play', () {
      test('should execute play on local data source', () async {
        // Arrange
        when(mockLocalDataSource.play())
            .thenAnswer((_) async {});

        // Act
        await repository.play();

        // Assert
        verify(mockLocalDataSource.play()).called(1);
      });
    });

    group('pause', () {
      test('should execute pause on local data source', () async {
        // Arrange
        when(mockLocalDataSource.pause())
            .thenAnswer((_) async {});

        // Act
        await repository.pause();

        // Assert
        verify(mockLocalDataSource.pause()).called(1);
      });
    });

    group('next', () {
      test('should execute next on local data source', () async {
        // Arrange
        when(mockLocalDataSource.next())
            .thenAnswer((_) async {});

        // Act
        await repository.next();

        // Assert
        verify(mockLocalDataSource.next()).called(1);
      });
    });

    group('previous', () {
      test('should execute previous on local data source', () async {
        // Arrange
        when(mockLocalDataSource.previous())
            .thenAnswer((_) async {});

        // Act
        await repository.previous();

        // Assert
        verify(mockLocalDataSource.previous()).called(1);
      });
    });

    group('setVolume', () {
      test('should set volume on local data source', () async {
        // Arrange
        const volume = 0.8;
        when(mockLocalDataSource.setVolume(volume))
            .thenAnswer((_) async {});

        // Act
        await repository.setVolume(volume);

        // Assert
        verify(mockLocalDataSource.setVolume(volume)).called(1);
      });
    });

    group('syncMediaAction', () {
      test('should sync media action via remote data source', () async {
        // Arrange
        const action = core.MediaAction.play;
        when(mockRemoteDataSource.syncMediaAction(action))
            .thenAnswer((_) async {});

        // Act
        await repository.syncMediaAction(action);

        // Assert
        verify(mockRemoteDataSource.syncMediaAction(action)).called(1);
      });

      test('should sync media action with data via remote data source', () async {
        // Arrange
        const action = core.MediaAction.setVolume;
        const data = {'volume': 0.5};
        when(mockRemoteDataSource.syncMediaAction(action, data: data))
            .thenAnswer((_) async {});

        // Act
        await repository.syncMediaAction(action, data: data);

        // Assert
        verify(mockRemoteDataSource.syncMediaAction(action, data: data)).called(1);
      });
    });

    // Simplified tests without monitoring since the data sources don't have those methods
    group('basic functionality', () {
      test('should handle basic media operations', () async {
        // Test that the repository can handle basic operations
        when(mockLocalDataSource.play()).thenAnswer((_) async {});
        when(mockLocalDataSource.pause()).thenAnswer((_) async {});
        when(mockLocalDataSource.next()).thenAnswer((_) async {});
        when(mockLocalDataSource.previous()).thenAnswer((_) async {});
        when(mockLocalDataSource.setVolume(any)).thenAnswer((_) async {});

        await repository.play();
        await repository.pause();
        await repository.next();
        await repository.previous();
        await repository.setVolume(0.5);

        verify(mockLocalDataSource.play()).called(1);
        verify(mockLocalDataSource.pause()).called(1);
        verify(mockLocalDataSource.next()).called(1);
        verify(mockLocalDataSource.previous()).called(1);
        verify(mockLocalDataSource.setVolume(0.5)).called(1);
      });
    });
  });
}