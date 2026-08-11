import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';
import 'package:core/core.dart' as core;
import 'package:media_control/src/domain/repositories/media_repository.dart';
import 'package:media_control/src/domain/usecases/set_volume_usecase.dart';
import 'package:media_control/src/exceptions/media_control_exceptions.dart';

import 'set_volume_usecase_test.mocks.dart';

@GenerateMocks([MediaRepository])
void main() {
  late SetVolumeUseCase useCase;
  late MockMediaRepository mockRepository;

  setUp(() {
    mockRepository = MockMediaRepository();
    useCase = SetVolumeUseCase(mockRepository);
  });

  group('SetVolumeUseCase', () {
    group('call', () {
      test('should set volume successfully with valid value', () async {
        // Arrange
        const volume = 0.7;
        when(mockRepository.setVolume(volume))
            .thenAnswer((_) async {});

        // Act
        await useCase.call(volume);

        // Assert
        verify(mockRepository.setVolume(volume)).called(1);
      });

      test('should set volume successfully with minimum value', () async {
        // Arrange
        const volume = 0.0;
        when(mockRepository.setVolume(volume))
            .thenAnswer((_) async {});

        // Act
        await useCase.call(volume);

        // Assert
        verify(mockRepository.setVolume(volume)).called(1);
      });

      test('should set volume successfully with maximum value', () async {
        // Arrange
        const volume = 1.0;
        when(mockRepository.setVolume(volume))
            .thenAnswer((_) async {});

        // Act
        await useCase.call(volume);

        // Assert
        verify(mockRepository.setVolume(volume)).called(1);
      });

      test('should throw MediaControlException when volume is below 0.0', () async {
        // Arrange
        const volume = -0.1;

        // Act & Assert
        expect(
          () => useCase.call(volume),
          throwsA(isA<MediaControlException>().having(
            (e) => e.message,
            'message',
            contains('Volume must be between 0.0 and 1.0'),
          )),
        );

        verifyNever(mockRepository.setVolume(any));
      });

      test('should throw MediaControlException when volume is above 1.0', () async {
        // Arrange
        const volume = 1.1;

        // Act & Assert
        expect(
          () => useCase.call(volume),
          throwsA(isA<MediaControlException>().having(
            (e) => e.message,
            'message',
            contains('Volume must be between 0.0 and 1.0'),
          )),
        );

        verifyNever(mockRepository.setVolume(any));
      });

      test('should throw MediaControlException when setVolume fails', () async {
        // Arrange
        const volume = 0.5;
        when(mockRepository.setVolume(volume))
            .thenThrow(Exception('Set volume failed'));

        // Act & Assert
        expect(
          () => useCase.call(volume),
          throwsA(isA<MediaControlException>()),
        );
      });
    });

    group('setVolumeAndSync', () {
      test('should set volume and sync successfully', () async {
        // Arrange
        const volume = 0.8;
        when(mockRepository.setVolume(volume))
            .thenAnswer((_) async {});
        when(mockRepository.syncMediaAction(
          core.MediaAction.setVolume,
          data: {'volume': volume},
        )).thenAnswer((_) async {});

        // Act
        await useCase.setVolumeAndSync(volume);

        // Assert
        verify(mockRepository.setVolume(volume)).called(1);
        verify(mockRepository.syncMediaAction(
          core.MediaAction.setVolume,
          data: {'volume': volume},
        )).called(1);
      });

      test('should throw MediaControlException when volume validation fails', () async {
        // Arrange
        const volume = 2.0;

        // Act & Assert
        expect(
          () => useCase.setVolumeAndSync(volume),
          throwsA(isA<MediaControlException>()),
        );

        verifyNever(mockRepository.setVolume(any));
        verifyNever(mockRepository.syncMediaAction(any, data: anyNamed('data')));
      });

      test('should throw MediaControlException when sync fails', () async {
        // Arrange
        const volume = 0.6;
        when(mockRepository.setVolume(volume))
            .thenAnswer((_) async {});
        when(mockRepository.syncMediaAction(
          core.MediaAction.setVolume,
          data: {'volume': volume},
        )).thenThrow(Exception('Sync failed'));

        // Act & Assert
        expect(
          () => useCase.setVolumeAndSync(volume),
          throwsA(isA<MediaControlException>()),
        );
      });
    });
  });
}