import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:core/core.dart';

// Mock repository that can simulate various error conditions
class MockErrorRepository implements MediaRepository {
  MediaState _currentState = const MediaState();
  final StreamController<MediaState> _stateController = StreamController<MediaState>.broadcast();
  final List<String> methodCalls = [];
  final Map<String, Exception> _methodExceptions = {};
  
  @override
  MediaState get currentState => _currentState;
  
  @override
  Stream<MediaState> get mediaStateStream => _stateController.stream;
  
  void setCurrentState(MediaState state) {
    _currentState = state;
    _stateController.add(state);
  }
  
  void setMethodException(String method, Exception exception) {
    _methodExceptions[method] = exception;
  }
  
  void clearMethodException(String method) {
    _methodExceptions.remove(method);
  }
  
  void clearAllExceptions() {
    _methodExceptions.clear();
  }
  
  Future<void> _checkForException(String method) async {
    if (_methodExceptions.containsKey(method)) {
      throw _methodExceptions[method]!;
    }
  }
  
  @override
  Future<void> play() async {
    await _checkForException('play');
    methodCalls.add('play');
    _currentState = _currentState.copyWith(playbackState: PlaybackState.playing);
    _stateController.add(_currentState);
  }
  
  @override
  Future<void> pause() async {
    await _checkForException('pause');
    methodCalls.add('pause');
    _currentState = _currentState.copyWith(playbackState: PlaybackState.paused);
    _stateController.add(_currentState);
  }
  
  @override
  Future<void> stop() async {
    await _checkForException('stop');
    methodCalls.add('stop');
    _currentState = _currentState.copyWith(
      playbackState: PlaybackState.stopped,
      position: Duration.zero,
    );
    _stateController.add(_currentState);
  }
  
  @override
  Future<void> next() async {
    await _checkForException('next');
    methodCalls.add('next');
  }
  
  @override
  Future<void> previous() async {
    await _checkForException('previous');
    methodCalls.add('previous');
  }
  
  @override
  Future<void> setVolume(double volume) async {
    await _checkForException('setVolume');
    methodCalls.add('setVolume:$volume');
    _currentState = _currentState.copyWith(volume: volume);
    _stateController.add(_currentState);
  }
  
  @override
  Future<void> seek(Duration position) async {
    await _checkForException('seek');
    methodCalls.add('seek:${position.inMilliseconds}');
    _currentState = _currentState.copyWith(position: position);
    _stateController.add(_currentState);
  }
  
  @override
  Future<void> toggleShuffle() async {
    await _checkForException('toggleShuffle');
    methodCalls.add('toggleShuffle');
    _currentState = _currentState.copyWith(isShuffleEnabled: !_currentState.isShuffleEnabled);
    _stateController.add(_currentState);
  }
  
  @override
  Future<void> toggleRepeat() async {
    await _checkForException('toggleRepeat');
    methodCalls.add('toggleRepeat');
    _currentState = _currentState.copyWith(isRepeatEnabled: !_currentState.isRepeatEnabled);
    _stateController.add(_currentState);
  }
  
  @override
  Future<List<MediaTrack>> getAvailableTracks() async {
    await _checkForException('getAvailableTracks');
    methodCalls.add('getAvailableTracks');
    return [
      const MediaTrack(id: '1', title: 'Track 1', artist: 'Artist 1'),
      const MediaTrack(id: '2', title: 'Track 2', artist: 'Artist 2'),
    ];
  }
  
  @override
  Future<void> playTrack(MediaTrack track) async {
    await _checkForException('playTrack');
    methodCalls.add('playTrack:${track.id}');
    _currentState = _currentState.copyWith(
      currentTrack: track,
      playbackState: PlaybackState.playing,
    );
    _stateController.add(_currentState);
  }
  
  @override
  Future<void> loadPlaylist(List<MediaTrack> tracks, {int initialIndex = 0}) async {
    await _checkForException('loadPlaylist');
    methodCalls.add('loadPlaylist:${tracks.length}:$initialIndex');
    _currentState = _currentState.copyWith(
      playlist: tracks,
      currentIndex: initialIndex,
      currentTrack: tracks.isNotEmpty ? tracks[initialIndex] : null,
    );
    _stateController.add(_currentState);
  }
  
  void clearMethodCalls() {
    methodCalls.clear();
  }
  
  void dispose() {
    _stateController.close();
  }
}

void main() {
  group('Error Handling Tests', () {
    late MockErrorRepository mockRepository;
    late MediaControlUseCase useCase;

    setUp(() {
      mockRepository = MockErrorRepository();
      useCase = MediaControlUseCase(mockRepository);
    });

    tearDown(() {
      mockRepository.dispose();
    });

    group('playback error handling', () {
      test('play method handles MediaPlaybackException', () async {
        // Arrange
        const exception = MediaPlaybackException('Audio codec not supported');
        mockRepository.setMethodException('play', exception);

        // Act & Assert
        expect(() => useCase.playPause(), throwsA(isA<MediaPlaybackException>()));
      });

      test('pause method handles MediaPlatformException', () async {
        // Arrange
        const state = MediaState(playbackState: PlaybackState.playing);
        mockRepository.setCurrentState(state);
        const exception = MediaPlatformException('Platform audio session error');
        mockRepository.setMethodException('pause', exception);

        // Act & Assert
        expect(() => useCase.playPause(), throwsA(isA<MediaPlatformException>()));
      });

      test('stop method handles MediaOperationTimeoutException', () async {
        // Arrange
        const exception = MediaOperationTimeoutException('Stop operation timed out');
        mockRepository.setMethodException('stop', exception);

        // Act & Assert
        expect(() => useCase.stop(), throwsA(isA<MediaOperationTimeoutException>()));
      });
    });

    group('navigation error handling', () {
      test('next method handles MediaNoMediaLoadedException', () async {
        // Arrange
        const track1 = MediaTrack(id: '1', title: 'Track 1', artist: 'Artist 1');
        const track2 = MediaTrack(id: '2', title: 'Track 2', artist: 'Artist 2');
        const state = MediaState(
          playlist: [track1, track2],
          currentIndex: 0, // Has next track
        );
        mockRepository.setCurrentState(state);
        const exception = MediaNoMediaLoadedException('No next track available');
        mockRepository.setMethodException('next', exception);

        // Act & Assert
        expect(() => useCase.next(), throwsA(isA<MediaNoMediaLoadedException>()));
      });

      test('previous method handles MediaUnsupportedActionException', () async {
        // Arrange
        const track1 = MediaTrack(id: '1', title: 'Track 1', artist: 'Artist 1');
        const track2 = MediaTrack(id: '2', title: 'Track 2', artist: 'Artist 2');
        const state = MediaState(
          playlist: [track1, track2],
          currentIndex: 1,
        );
        mockRepository.setCurrentState(state);
        const exception = MediaUnsupportedActionException('Previous not supported');
        mockRepository.setMethodException('previous', exception);

        // Act & Assert
        expect(() => useCase.previous(), throwsA(isA<MediaUnsupportedActionException>()));
      });
    });

    group('volume error handling', () {
      test('setVolume handles MediaInvalidVolumeException', () async {
        // Arrange
        const exception = MediaInvalidVolumeException('Volume out of range');
        mockRepository.setMethodException('setVolume', exception);

        // Act & Assert
        expect(() => useCase.setVolume(0.5), throwsA(isA<MediaInvalidVolumeException>()));
      });

      test('volumeUp handles MediaAudioDeviceUnavailableException', () async {
        // Arrange
        const state = MediaState(volume: 0.5);
        mockRepository.setCurrentState(state);
        const exception = MediaAudioDeviceUnavailableException('No audio output device');
        mockRepository.setMethodException('setVolume', exception);

        // Act & Assert
        expect(() => useCase.volumeUp(), throwsA(isA<MediaAudioDeviceUnavailableException>()));
      });

      test('volumeDown handles MediaPermissionDeniedException', () async {
        // Arrange
        const state = MediaState(volume: 0.5);
        mockRepository.setCurrentState(state);
        const exception = MediaPermissionDeniedException('Audio permission denied');
        mockRepository.setMethodException('setVolume', exception);

        // Act & Assert
        expect(() => useCase.volumeDown(), throwsA(isA<MediaPermissionDeniedException>()));
      });
    });

    group('seek error handling', () {
      test('seek handles MediaFileNotFoundException', () async {
        // Arrange
        const track = MediaTrack(id: '1', title: 'Track 1', artist: 'Artist 1');
        const state = MediaState(
          currentTrack: track,
          duration: Duration(minutes: 3),
        );
        mockRepository.setCurrentState(state);
        const exception = MediaFileNotFoundException('Audio file not found');
        mockRepository.setMethodException('seek', exception);

        // Act & Assert
        expect(() => useCase.seek(const Duration(seconds: 30)), throwsA(isA<MediaFileNotFoundException>()));
      });

      test('seek handles MediaNetworkException', () async {
        // Arrange
        const track = MediaTrack(id: '1', title: 'Remote Track', artist: 'Artist 1');
        const state = MediaState(
          currentTrack: track,
          duration: Duration(minutes: 3),
        );
        mockRepository.setCurrentState(state);
        const exception = MediaNetworkException('Network connection failed');
        mockRepository.setMethodException('seek', exception);

        // Act & Assert
        expect(() => useCase.seek(const Duration(seconds: 30)), throwsA(isA<MediaNetworkException>()));
      });
    });

    group('playlist error handling', () {
      test('loadPlaylist handles MediaInitializationException', () async {
        // Arrange
        const tracks = [
          MediaTrack(id: '1', title: 'Track 1', artist: 'Artist 1'),
        ];
        const exception = MediaInitializationException('Media system not initialized');
        mockRepository.setMethodException('loadPlaylist', exception);

        // Act & Assert
        expect(() => useCase.loadPlaylist(tracks), throwsA(isA<MediaInitializationException>()));
      });

      test('playTrack handles MediaPlaybackException', () async {
        // Arrange
        const track = MediaTrack(id: '1', title: 'Track 1', artist: 'Artist 1');
        const exception = MediaPlaybackException('Failed to play track');
        mockRepository.setMethodException('playTrack', exception);

        // Act & Assert
        expect(() => useCase.playTrack(track), throwsA(isA<MediaPlaybackException>()));
      });

      test('getAvailableTracks handles MediaNetworkException', () async {
        // Arrange
        const exception = MediaNetworkException('Failed to fetch track list');
        mockRepository.setMethodException('getAvailableTracks', exception);

        // Act & Assert
        expect(() => useCase.getAvailableTracks(), throwsA(isA<MediaNetworkException>()));
      });
    });

    group('toggle operations error handling', () {
      test('toggleShuffle handles MediaUnsupportedActionException', () async {
        // Arrange
        const exception = MediaUnsupportedActionException('Shuffle not supported');
        mockRepository.setMethodException('toggleShuffle', exception);

        // Act & Assert
        expect(() => useCase.toggleShuffle(), throwsA(isA<MediaUnsupportedActionException>()));
      });

      test('toggleRepeat handles MediaPlatformException', () async {
        // Arrange
        const exception = MediaPlatformException('Repeat mode not available');
        mockRepository.setMethodException('toggleRepeat', exception);

        // Act & Assert
        expect(() => useCase.toggleRepeat(), throwsA(isA<MediaPlatformException>()));
      });
    });

    group('error recovery scenarios', () {
      test('successful operation after error recovery', () async {
        // Arrange - first call fails
        const exception = MediaPlaybackException('Temporary playback error');
        mockRepository.setMethodException('play', exception);

        // Act - first call should fail
        expect(() => useCase.playPause(), throwsA(isA<MediaPlaybackException>()));

        // Arrange - clear the error for recovery
        mockRepository.clearMethodException('play');
        const state = MediaState(playbackState: PlaybackState.paused);
        mockRepository.setCurrentState(state);

        // Act - second call should succeed
        await useCase.playPause();

        // Assert
        expect(mockRepository.methodCalls, contains('play'));
      });

      test('multiple error types in sequence', () async {
        // Test sequence of different errors and recoveries
        
        // 1. Play fails with playback error
        mockRepository.setMethodException('play', const MediaPlaybackException('Codec error'));
        expect(() => useCase.playPause(), throwsA(isA<MediaPlaybackException>()));
        
        // 2. Volume fails with device error
        mockRepository.setMethodException('setVolume', const MediaAudioDeviceUnavailableException('No device'));
        expect(() => useCase.setVolume(0.5), throwsA(isA<MediaAudioDeviceUnavailableException>()));
        
        // 3. Seek fails with file error
        const track = MediaTrack(id: '1', title: 'Track 1', artist: 'Artist 1');
        const state = MediaState(currentTrack: track, duration: Duration(minutes: 3));
        mockRepository.setCurrentState(state);
        mockRepository.setMethodException('seek', const MediaFileNotFoundException('File missing'));
        expect(() => useCase.seek(const Duration(seconds: 30)), throwsA(isA<MediaFileNotFoundException>()));
        
        // 4. Clear all errors and verify recovery
        mockRepository.clearAllExceptions();
        mockRepository.clearMethodCalls();
        
        await useCase.playPause();
        await useCase.setVolume(0.7);
        await useCase.seek(const Duration(seconds: 60));
        
        expect(mockRepository.methodCalls, contains('play'));
        expect(mockRepository.methodCalls, contains('setVolume:0.7'));
        expect(mockRepository.methodCalls, contains('seek:60000'));
      });

      test('partial operation success with some failures', () async {
        // Arrange - only setVolume fails
        mockRepository.setMethodException('setVolume', const MediaInvalidVolumeException('Invalid volume'));
        
        const track = MediaTrack(id: '1', title: 'Track 1', artist: 'Artist 1');
        const state = MediaState(
          currentTrack: track,
          playbackState: PlaybackState.paused,
          duration: Duration(minutes: 3),
        );
        mockRepository.setCurrentState(state);

        // Act - play should succeed
        await useCase.playPause();
        expect(mockRepository.methodCalls, contains('play'));

        // Act - seek should succeed
        await useCase.seek(const Duration(seconds: 30));
        expect(mockRepository.methodCalls, contains('seek:30000'));

        // Act - volume should fail
        expect(() => useCase.setVolume(0.5), throwsA(isA<MediaInvalidVolumeException>()));
      });
    });

    group('error propagation', () {
      test('exceptions are properly propagated without modification', () async {
        // Arrange
        const originalException = MediaPlaybackException(
          'Original error message',
          {'context': 'test_context'},
        );
        mockRepository.setMethodException('play', originalException);

        // Act & Assert
        try {
          await useCase.playPause();
          fail('Expected exception to be thrown');
        } catch (e) {
          expect(e, equals(originalException));
          expect((e as MediaPlaybackException).error, MediaError.playbackFailed);
          expect(e.context?['context'], 'test_context');
        }
      });

      test('generic exceptions are handled gracefully', () async {
        // Arrange
        final genericException = Exception('Generic error');
        mockRepository.setMethodException('play', genericException);

        // Act & Assert
        expect(() => useCase.playPause(), throwsA(isA<Exception>()));
      });
    });

    group('state consistency during errors', () {
      test('state remains consistent when play fails', () async {
        // Arrange
        const initialState = MediaState(playbackState: PlaybackState.paused);
        mockRepository.setCurrentState(initialState);
        mockRepository.setMethodException('play', const MediaPlaybackException('Play failed'));

        // Act
        try {
          await useCase.playPause();
        } catch (e) {
          // Expected to fail
        }

        // Assert - state should remain unchanged
        expect(useCase.currentState.playbackState, PlaybackState.paused);
      });

      test('state remains consistent when volume change fails', () async {
        // Arrange
        const initialState = MediaState(volume: 0.5);
        mockRepository.setCurrentState(initialState);
        mockRepository.setMethodException('setVolume', const MediaInvalidVolumeException('Volume failed'));

        // Act
        try {
          await useCase.setVolume(0.8);
        } catch (e) {
          // Expected to fail
        }

        // Assert - volume should remain unchanged
        expect(useCase.currentState.volume, 0.5);
      });

      test('state remains consistent when seek fails', () async {
        // Arrange
        const track = MediaTrack(id: '1', title: 'Track 1', artist: 'Artist 1');
        const initialState = MediaState(
          currentTrack: track,
          position: Duration(seconds: 10),
          duration: Duration(minutes: 3),
        );
        mockRepository.setCurrentState(initialState);
        mockRepository.setMethodException('seek', const MediaFileNotFoundException('Seek failed'));

        // Act
        try {
          await useCase.seek(const Duration(seconds: 60));
        } catch (e) {
          // Expected to fail
        }

        // Assert - position should remain unchanged
        expect(useCase.currentState.position, Duration(seconds: 10));
      });
    });
  });
}