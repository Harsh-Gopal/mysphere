import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';
import 'package:core/core.dart' as core;
import 'package:media_control/src/domain/repositories/media_repository.dart';
import 'package:media_control/src/domain/usecases/play_media_usecase.dart';
import 'package:media_control/src/exceptions/media_control_exceptions.dart';

import 'play_media_usecase_test.mocks.dart';

@GenerateMocks([MediaRepository])
void main() {
  late PlayMediaUseCase useCase;
  late MockMediaRepository mockRepository;

  setUp(() {
    mockRepository = MockMediaRepository();
    useCase = PlayMediaUseCase(mockRepository);
  });

  group('PlayMediaUseCase', () {
    final testMediaState = core.MediaState.initial().copyWith(
      playbackState: core.PlaybackState.paused,
      volume: 0.5,
      currentTrack: const core.MediaTrack(
        id: 'test-track',
        title: 'Test Track',
        artist: 'Test Artist',
        duration: Duration(minutes: 3),
      ),
      position: Duration.zero,
      duration: const Duration(minutes: 3),
    );

    group('call', () {
      test('should play media successfully when not already playing', () async {
        // Arrange
        when(mockRepository.getCurrentMediaState())
            .thenAnswer((_) async => testMediaState);
        when(mockRepository.play())
            .thenAnswer((_) async {});

        // Act
        await useCase.call();

        // Assert
        verify(mockRepository.getCurrentMediaState()).called(1);
        verify(mockRepository.play()).called(1);
      });

      test('should not play when media is already playing', () async {
        // Arrange
        final playingState = testMediaState.copyWith(playbackState: core.PlaybackState.playing);
        when(mockRepository.getCurrentMediaState())
            .thenAnswer((_) async => playingState);

        // Act
        await useCase.call();

        // Assert
        verify(mockRepository.getCurrentMediaState()).called(1);
        verifyNever(mockRepository.play());
      });

      test('should throw MediaControlException when getCurrentMediaState fails', () async {
        // Arrange
        when(mockRepository.getCurrentMediaState())
            .thenThrow(Exception('Failed to get state'));

        // Act & Assert
        expect(
          () => useCase.call(),
          throwsA(isA<MediaControlException>()),
        );
      });

      test('should throw MediaControlException when play fails', () async {
        // Arrange
        when(mockRepository.getCurrentMediaState())
            .thenAnswer((_) async => testMediaState);
        when(mockRepository.play())
            .thenThrow(Exception('Play failed'));

        // Act & Assert
        expect(
          () => useCase.call(),
          throwsA(isA<MediaControlException>()),
        );
      });
    });

    group('playAndSync', () {
      test('should play and sync successfully', () async {
        // Arrange
        when(mockRepository.getCurrentMediaState())
            .thenAnswer((_) async => testMediaState);
        when(mockRepository.play())
            .thenAnswer((_) async {});
        when(mockRepository.syncMediaAction(core.MediaAction.play))
            .thenAnswer((_) async {});

        // Act
        await useCase.playAndSync();

        // Assert
        verify(mockRepository.getCurrentMediaState()).called(1);
        verify(mockRepository.play()).called(1);
        verify(mockRepository.syncMediaAction(core.MediaAction.play)).called(1);
      });

      test('should throw MediaControlException when sync fails', () async {
        // Arrange
        when(mockRepository.getCurrentMediaState())
            .thenAnswer((_) async => testMediaState);
        when(mockRepository.play())
            .thenAnswer((_) async {});
        when(mockRepository.syncMediaAction(core.MediaAction.play))
            .thenThrow(Exception('Sync failed'));

        // Act & Assert
        expect(
          () => useCase.playAndSync(),
          throwsA(isA<MediaControlException>()),
        );
      });
    });
  });
}