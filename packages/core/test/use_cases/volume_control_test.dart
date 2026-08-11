import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:core/core.dart';

// Mock repository specifically for volume testing
class MockVolumeRepository implements MediaRepository {
  MediaState _currentState = const MediaState();
  final StreamController<MediaState> _stateController = StreamController<MediaState>.broadcast();
  final List<String> methodCalls = [];
  final List<Exception> _exceptions = [];
  
  @override
  MediaState get currentState => _currentState;
  
  @override
  Stream<MediaState> get mediaStateStream => _stateController.stream;
  
  void setCurrentState(MediaState state) {
    _currentState = state;
    _stateController.add(state);
  }
  
  void addException(Exception exception) {
    _exceptions.add(exception);
  }
  
  Future<void> _checkForException() async {
    if (_exceptions.isNotEmpty) {
      final exception = _exceptions.removeAt(0);
      throw exception;
    }
  }
  
  @override
  Future<void> setVolume(double volume) async {
    await _checkForException();
    methodCalls.add('setVolume:$volume');
    // Simulate volume change in state
    _currentState = _currentState.copyWith(volume: volume);
    _stateController.add(_currentState);
  }
  
  // Stub implementations for other methods
  @override
  Future<void> play() async {
    await _checkForException();
    methodCalls.add('play');
  }
  
  @override
  Future<void> pause() async {
    await _checkForException();
    methodCalls.add('pause');
  }
  
  @override
  Future<void> stop() async {
    await _checkForException();
    methodCalls.add('stop');
  }
  
  @override
  Future<void> next() async {
    await _checkForException();
    methodCalls.add('next');
  }
  
  @override
  Future<void> previous() async {
    await _checkForException();
    methodCalls.add('previous');
  }
  
  @override
  Future<void> seek(Duration position) async {
    await _checkForException();
    methodCalls.add('seek:${position.inMilliseconds}');
  }
  
  @override
  Future<void> toggleShuffle() async {
    await _checkForException();
    methodCalls.add('toggleShuffle');
  }
  
  @override
  Future<void> toggleRepeat() async {
    await _checkForException();
    methodCalls.add('toggleRepeat');
  }
  
  @override
  Future<List<MediaTrack>> getAvailableTracks() async {
    await _checkForException();
    methodCalls.add('getAvailableTracks');
    return [];
  }
  
  @override
  Future<void> playTrack(MediaTrack track) async {
    await _checkForException();
    methodCalls.add('playTrack:${track.id}');
  }
  
  @override
  Future<void> loadPlaylist(List<MediaTrack> tracks, {int initialIndex = 0}) async {
    await _checkForException();
    methodCalls.add('loadPlaylist:${tracks.length}:$initialIndex');
  }
  
  void clearMethodCalls() {
    methodCalls.clear();
  }
  
  void dispose() {
    _stateController.close();
  }
}

void main() {
  group('Volume Control Tests', () {
    late MockVolumeRepository mockRepository;
    late MediaControlUseCase useCase;

    setUp(() {
      mockRepository = MockVolumeRepository();
      useCase = MediaControlUseCase(mockRepository);
    });

    tearDown(() {
      mockRepository.dispose();
    });

    group('setVolume bounds checking', () {
      test('setVolume clamps negative values to 0.0', () async {
        // Act
        await useCase.setVolume(-0.5);

        // Assert
        expect(mockRepository.methodCalls, contains('setVolume:0.0'));
      });

      test('setVolume clamps values above 1.0 to 1.0', () async {
        // Act
        await useCase.setVolume(1.5);

        // Assert
        expect(mockRepository.methodCalls, contains('setVolume:1.0'));
      });

      test('setVolume accepts valid values between 0.0 and 1.0', () async {
        final testValues = [0.0, 0.25, 0.5, 0.75, 1.0];

        for (final value in testValues) {
          mockRepository.clearMethodCalls();
          await useCase.setVolume(value);
          expect(mockRepository.methodCalls, contains('setVolume:$value'));
        }
      });

      test('setVolume handles extreme negative values', () async {
        // Act
        await useCase.setVolume(-999.0);

        // Assert
        expect(mockRepository.methodCalls, contains('setVolume:0.0'));
      });

      test('setVolume handles extreme positive values', () async {
        // Act
        await useCase.setVolume(999.0);

        // Assert
        expect(mockRepository.methodCalls, contains('setVolume:1.0'));
      });

      test('setVolume handles double precision edge cases', () async {
        // Test very small positive value
        await useCase.setVolume(0.0000001);
        expect(mockRepository.methodCalls, contains('setVolume:1e-7'));

        mockRepository.clearMethodCalls();

        // Test value very close to 1.0
        await useCase.setVolume(0.9999999);
        expect(mockRepository.methodCalls, contains('setVolume:0.9999999'));
      });

      test('setVolume handles NaN values', () async {
        // Act
        await useCase.setVolume(double.nan);

        // Assert - NaN should be clamped to 1.0 (NaN.clamp(0.0, 1.0) returns 1.0)
        expect(mockRepository.methodCalls, contains('setVolume:1.0'));
      });

      test('setVolume handles infinity values', () async {
        // Test positive infinity
        await useCase.setVolume(double.infinity);
        expect(mockRepository.methodCalls, contains('setVolume:1.0'));

        mockRepository.clearMethodCalls();

        // Test negative infinity
        await useCase.setVolume(double.negativeInfinity);
        expect(mockRepository.methodCalls, contains('setVolume:0.0'));
      });
    });

    group('volumeUp bounds checking', () {
      test('volumeUp increases volume by 0.1', () async {
        // Arrange
        const state = MediaState(volume: 0.5);
        mockRepository.setCurrentState(state);

        // Act
        await useCase.volumeUp();

        // Assert
        expect(mockRepository.methodCalls, contains('setVolume:0.6'));
      });

      test('volumeUp clamps at maximum volume', () async {
        // Arrange
        const state = MediaState(volume: 1.0);
        mockRepository.setCurrentState(state);

        // Act
        await useCase.volumeUp();

        // Assert
        expect(mockRepository.methodCalls, contains('setVolume:1.0'));
      });

      test('volumeUp clamps when increase would exceed maximum', () async {
        // Arrange
        const state = MediaState(volume: 0.95);
        mockRepository.setCurrentState(state);

        // Act
        await useCase.volumeUp();

        // Assert
        expect(mockRepository.methodCalls, contains('setVolume:1.0'));
      });

      test('volumeUp handles edge case near maximum', () async {
        // Arrange
        const state = MediaState(volume: 0.999);
        mockRepository.setCurrentState(state);

        // Act
        await useCase.volumeUp();

        // Assert
        expect(mockRepository.methodCalls, contains('setVolume:1.0'));
      });

      test('volumeUp from minimum volume', () async {
        // Arrange
        const state = MediaState(volume: 0.0);
        mockRepository.setCurrentState(state);

        // Act
        await useCase.volumeUp();

        // Assert
        expect(mockRepository.methodCalls, contains('setVolume:0.1'));
      });
    });

    group('volumeDown bounds checking', () {
      test('volumeDown decreases volume by 0.1', () async {
        // Arrange
        const state = MediaState(volume: 0.5);
        mockRepository.setCurrentState(state);

        // Act
        await useCase.volumeDown();

        // Assert
        expect(mockRepository.methodCalls, contains('setVolume:0.4'));
      });

      test('volumeDown clamps at minimum volume', () async {
        // Arrange
        const state = MediaState(volume: 0.0);
        mockRepository.setCurrentState(state);

        // Act
        await useCase.volumeDown();

        // Assert
        expect(mockRepository.methodCalls, contains('setVolume:0.0'));
      });

      test('volumeDown clamps when decrease would go below minimum', () async {
        // Arrange
        const state = MediaState(volume: 0.05);
        mockRepository.setCurrentState(state);

        // Act
        await useCase.volumeDown();

        // Assert
        expect(mockRepository.methodCalls, contains('setVolume:0.0'));
      });

      test('volumeDown handles edge case near minimum', () async {
        // Arrange
        const state = MediaState(volume: 0.001);
        mockRepository.setCurrentState(state);

        // Act
        await useCase.volumeDown();

        // Assert
        expect(mockRepository.methodCalls, contains('setVolume:0.0'));
      });

      test('volumeDown from maximum volume', () async {
        // Arrange
        const state = MediaState(volume: 1.0);
        mockRepository.setCurrentState(state);

        // Act
        await useCase.volumeDown();

        // Assert
        expect(mockRepository.methodCalls, contains('setVolume:0.9'));
      });
    });

    group('volume precision and rounding', () {
      test('volumeUp maintains precision', () async {
        // Arrange
        const state = MediaState(volume: 0.33);
        mockRepository.setCurrentState(state);

        // Act
        await useCase.volumeUp();

        // Assert - Account for floating point precision
        final call = mockRepository.methodCalls.first;
        final volumeStr = call.split(':')[1];
        final volume = double.parse(volumeStr);
        expect(volume, closeTo(0.43, 0.0001));
      });

      test('volumeDown maintains precision', () async {
        // Arrange
        const state = MediaState(volume: 0.77);
        mockRepository.setCurrentState(state);

        // Act
        await useCase.volumeDown();

        // Assert - Account for floating point precision
        final call = mockRepository.methodCalls.first;
        final volumeStr = call.split(':')[1];
        final volume = double.parse(volumeStr);
        expect(volume, closeTo(0.67, 0.0001));
      });

      test('volume operations handle floating point precision', () async {
        // Test a value that might cause floating point precision issues
        const state = MediaState(volume: 0.1);
        mockRepository.setCurrentState(state);

        await useCase.volumeUp();
        // 0.1 + 0.1 should equal 0.2, but floating point might give 0.20000000000000004
        // The clamp operation should handle this correctly
        final call = mockRepository.methodCalls.first;
        final volumeStr = call.split(':')[1];
        final volume = double.parse(volumeStr);
        expect(volume, closeTo(0.2, 0.0001));
      });
    });

    group('volume error handling', () {
      test('setVolume handles repository exceptions', () async {
        // Arrange
        mockRepository.addException(Exception('Volume control failed'));

        // Act & Assert
        expect(() => useCase.setVolume(0.5), throwsException);
      });

      test('volumeUp handles repository exceptions', () async {
        // Arrange
        const state = MediaState(volume: 0.5);
        mockRepository.setCurrentState(state);
        mockRepository.addException(Exception('Volume up failed'));

        // Act & Assert
        expect(() => useCase.volumeUp(), throwsException);
      });

      test('volumeDown handles repository exceptions', () async {
        // Arrange
        const state = MediaState(volume: 0.5);
        mockRepository.setCurrentState(state);
        mockRepository.addException(Exception('Volume down failed'));

        // Act & Assert
        expect(() => useCase.volumeDown(), throwsException);
      });
    });

    group('volume state consistency', () {
      test('volume changes are reflected in state stream', () async {
        // Arrange
        const initialState = MediaState(volume: 0.5);
        mockRepository.setCurrentState(initialState);

        // Act
        await useCase.setVolume(0.8);

        // Assert
        expect(useCase.currentState.volume, 0.8);
      });

      test('volumeUp changes are reflected in state', () async {
        // Arrange
        const initialState = MediaState(volume: 0.5);
        mockRepository.setCurrentState(initialState);

        // Act
        await useCase.volumeUp();

        // Assert
        expect(useCase.currentState.volume, 0.6);
      });

      test('volumeDown changes are reflected in state', () async {
        // Arrange
        const initialState = MediaState(volume: 0.5);
        mockRepository.setCurrentState(initialState);

        // Act
        await useCase.volumeDown();

        // Assert
        expect(useCase.currentState.volume, 0.4);
      });
    });

    group('volume validation edge cases', () {
      test('multiple rapid volume changes maintain bounds', () async {
        // Start at mid volume
        const initialState = MediaState(volume: 0.5);
        mockRepository.setCurrentState(initialState);

        // Rapidly increase volume multiple times
        for (int i = 0; i < 10; i++) {
          await useCase.volumeUp();
        }

        // Should be clamped at 1.0
        expect(useCase.currentState.volume, 1.0);

        // Rapidly decrease volume multiple times
        for (int i = 0; i < 15; i++) {
          await useCase.volumeDown();
        }

        // Should be clamped at 0.0
        expect(useCase.currentState.volume, 0.0);
      });

      test('volume bounds are maintained across different operations', () async {
        // Test sequence: set to max, try to increase, set to min, try to decrease
        await useCase.setVolume(1.0);
        expect(useCase.currentState.volume, 1.0);

        await useCase.volumeUp();
        expect(useCase.currentState.volume, 1.0); // Should stay at max

        await useCase.setVolume(0.0);
        expect(useCase.currentState.volume, 0.0);

        await useCase.volumeDown();
        expect(useCase.currentState.volume, 0.0); // Should stay at min
      });
    });
  });
}