import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';
import 'package:core/core.dart';
import 'package:clipboard_sync/src/domain/entities/clipboard_content.dart';
import 'package:clipboard_sync/src/domain/repositories/clipboard_repository.dart';
import 'package:clipboard_sync/src/domain/usecases/sync_clipboard_usecase.dart';

import 'sync_clipboard_usecase_test.mocks.dart';

@GenerateMocks([ClipboardRepository])
void main() {
  late SyncClipboardUseCase useCase;
  late MockClipboardRepository mockRepository;

  setUp(() {
    mockRepository = MockClipboardRepository();
    useCase = SyncClipboardUseCase(mockRepository);
  });

  group('SyncClipboardUseCase', () {
    const deviceId = 'test-device-123';
    final testContent = ClipboardContent(
      id: 'test-id',
      deviceId: deviceId,
      type: ClipboardContentType.text,
      content: 'Test clipboard content',
      timestamp: DateTime.now(),
    );

    group('syncCurrentClipboard', () {
      test('should sync current clipboard content successfully', () async {
        // Arrange
        when(mockRepository.getCurrentClipboard())
            .thenAnswer((_) async => testContent);
        when(mockRepository.syncClipboard(testContent))
            .thenAnswer((_) async {});

        // Act
        await useCase.syncCurrentClipboard(deviceId);

        // Assert
        verify(mockRepository.getCurrentClipboard()).called(1);
        verify(mockRepository.syncClipboard(testContent)).called(1);
      });

      test('should handle null current clipboard gracefully', () async {
        // Arrange
        when(mockRepository.getCurrentClipboard())
            .thenAnswer((_) async => null);

        // Act
        await useCase.syncCurrentClipboard(deviceId);

        // Assert
        verify(mockRepository.getCurrentClipboard()).called(1);
        verifyNever(mockRepository.syncClipboard(any));
      });

      test('should throw SyncException when getCurrentClipboard fails', () async {
        // Arrange
        when(mockRepository.getCurrentClipboard())
            .thenThrow(Exception('Failed to get clipboard'));

        // Act & Assert
        expect(
          () => useCase.syncCurrentClipboard(deviceId),
          throwsA(isA<SyncException>()),
        );
      });

      test('should throw SyncException when syncClipboard fails', () async {
        // Arrange
        when(mockRepository.getCurrentClipboard())
            .thenAnswer((_) async => testContent);
        when(mockRepository.syncClipboard(testContent))
            .thenThrow(Exception('Sync failed'));

        // Act & Assert
        expect(
          () => useCase.syncCurrentClipboard(deviceId),
          throwsA(isA<SyncException>()),
        );
      });
    });

    group('syncClipboard', () {
      test('should sync specific clipboard content successfully', () async {
        // Arrange
        when(mockRepository.syncClipboard(testContent))
            .thenAnswer((_) async {});

        // Act
        await useCase.syncClipboard(testContent);

        // Assert
        verify(mockRepository.syncClipboard(testContent)).called(1);
      });

      test('should throw SyncException when sync fails', () async {
        // Arrange
        when(mockRepository.syncClipboard(testContent))
            .thenThrow(Exception('Sync failed'));

        // Act & Assert
        expect(
          () => useCase.syncClipboard(testContent),
          throwsA(isA<SyncException>()),
        );
      });
    });
  });
}