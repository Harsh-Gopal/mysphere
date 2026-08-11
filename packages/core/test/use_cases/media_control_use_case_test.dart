import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:core/core.dart';

// Mock implementation for testing
class MockMediaRepository implements MediaRepository {
  MediaState _currentState = const MediaState();
  final List<MediaTrack> _availableTracks = [];
  final StreamController<MediaState> _stateController = StreamController<MediaState>.broadcast();
  
  @override
  MediaState get currentState => _currentState;
  
  @override
  Stream<MediaState> get mediaStateStream => _stateController.stream;
  
  // Track method calls for verification
  final List<String> methodCalls = [];
  final List<Exception> _exceptions = [];
  
  void setCurrentState(MediaState state) {
    _currentState = state;
    _stateController.add(state);
  }
  
  void addException(Exception exception) {
    _exceptions.add(exception);
  }
  
  void clearExceptions() {
    _exceptions.clear();
  }
  
  Future<void> _checkForException() async {
    if (_exceptions.isNotEmpty) {
      final exception = _exceptions.removeAt(0);
      throw exception;
    }
  }
  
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
  Future<void> setVolume(double volume) async {
    await _checkForException();
    methodCalls.add('setVolume:$volume');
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
    return _availableTracks;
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
  group('MediaControlUseCase', () {
    late MockMediaRepository mockRepository;
    late MediaControlUseCase useCase;

    setUp(() {
      mockRepository = MockMediaRepository();
      useCase = MediaControlUseCase(mockRepository);
    });

    group('playPause', () {
      test('calls play when currently paused', () async {
        // Arrange
        const state = MediaState(playbackState: PlaybackState.paused);
        mockRepository.setCurrentState(state);

        // Act
        await useCase.playPause();

        // Assert
        expect(mockRepository.methodCalls, contains('play'));
        expect(mockRepository.methodCalls, isNot(contains('pause')));
      });

      test('calls pause when currently playing', () async {
        // Arrange
        const state = MediaState(playbackState: PlaybackState.playing);
        mockRepository.setCurrentState(state);

        // Act
        await useCase.playPause();

        // Assert
        expect(mockRepository.methodCalls, contains('pause'));
        expect(mockRepository.methodCalls, isNot(contains('play')));
      });

      test('calls play when currently stopped', () async {
        // Arrange
        const state = MediaState(playbackState: PlaybackState.stopped);
        mockRepository.setCurrentState(state);

        // Act
        await useCase.playPause();

        // Assert
        expect(mockRepository.methodCalls, contains('play'));
      });
    });

    group('stop functionality', () {
      test('calls stop method', () async {
        // Act
        await useCase.stop();

        // Assert
        expect(mockRepository.methodCalls, contains('stop'));
      });
    });

    group('playlist navigation', () {
      test('next calls repository next when hasNextTrack is true', () async {
        // Arrange
        const track1 = MediaTrack(id: '1', title: 'Track 1', artist: 'Artist 1');
        const track2 = MediaTrack(id: '2', title: 'Track 2', artist: 'Artist 2');
        const state = MediaState(
          playlist: [track1, track2],
          currentIndex: 0,
          currentTrack: track1,
        );
        mockRepository.setCurrentState(state);

        // Act
        await useCase.next();

        // Assert
        expect(mockRepository.methodCalls, contains('next'));
      });

      test('next does not call repository when hasNextTrack is false', () async {
        // Arrange
        const track1 = MediaTrack(id: '1', title: 'Track 1', artist: 'Artist 1');
        const state = MediaState(
          playlist: [track1],
          currentIndex: 0,
          currentTrack: track1,
        );
        mockRepository.setCurrentState(state);

        // Act
        await useCase.next();

        // Assert
        expect(mockRepository.methodCalls, isNot(contains('next')));
      });

      test('previous calls repository previous when hasPreviousTrack is true', () async {
        // Arrange
        const track1 = MediaTrack(id: '1', title: 'Track 1', artist: 'Artist 1');
        const track2 = MediaTrack(id: '2', title: 'Track 2', artist: 'Artist 2');
        const state = MediaState(
          playlist: [track1, track2],
          currentIndex: 1,
          currentTrack: track2,
        );
        mockRepository.setCurrentState(state);

        // Act
        await useCase.previous();

        // Assert
        expect(mockRepository.methodCalls, contains('previous'));
      });

      test('previous does not call repository when hasPreviousTrack is false', () async {
        // Arrange
        const track1 = MediaTrack(id: '1', title: 'Track 1', artist: 'Artist 1');
        const state = MediaState(
          playlist: [track1],
          currentIndex: 0,
          currentTrack: track1,
        );
        mockRepository.setCurrentState(state);

        // Act
        await useCase.previous();

        // Assert
        expect(mockRepository.methodCalls, isNot(contains('previous')));
      });
    });

    group('volume control', () {
      test('volumeUp increases volume by 0.1', () async {
        // Arrange
        const state = MediaState(volume: 0.5);
        mockRepository.setCurrentState(state);

        // Act
        await useCase.volumeUp();

        // Assert
        expect(mockRepository.methodCalls, contains('setVolume:0.6'));
      });

      test('volumeUp clamps at 1.0', () async {
        // Arrange
        const state = MediaState(volume: 0.95);
        mockRepository.setCurrentState(state);

        // Act
        await useCase.volumeUp();

        // Assert
        expect(mockRepository.methodCalls, contains('setVolume:1.0'));
      });

      test('volumeDown decreases volume by 0.1', () async {
        // Arrange
        const state = MediaState(volume: 0.5);
        mockRepository.setCurrentState(state);

        // Act
        await useCase.volumeDown();

        // Assert
        expect(mockRepository.methodCalls, contains('setVolume:0.4'));
      });

      test('volumeDown clamps at 0.0', () async {
        // Arrange
        const state = MediaState(volume: 0.05);
        mockRepository.setCurrentState(state);

        // Act
        await useCase.volumeDown();

        // Assert
        expect(mockRepository.methodCalls, contains('setVolume:0.0'));
      });

      test('setVolume clamps input between 0.0 and 1.0', () async {
        // Act & Assert
        await useCase.setVolume(-0.5);
        expect(mockRepository.methodCalls, contains('setVolume:0.0'));

        mockRepository.clearMethodCalls();
        await useCase.setVolume(1.5);
        expect(mockRepository.methodCalls, contains('setVolume:1.0'));

        mockRepository.clearMethodCalls();
        await useCase.setVolume(0.7);
        expect(mockRepository.methodCalls, contains('setVolume:0.7'));
      });
    });

    group('seek functionality', () {
      test('seek clamps position to valid range', () async {
        // Arrange
        const track = MediaTrack(id: '1', title: 'Track 1', artist: 'Artist 1');
        const state = MediaState(
          currentTrack: track,
          duration: Duration(minutes: 3), // 180 seconds
        );
        mockRepository.setCurrentState(state);

        // Act - seek beyond duration
        await useCase.seek(const Duration(minutes: 5));

        // Assert - should clamp to duration
        expect(mockRepository.methodCalls, contains('seek:180000'));
      });

      test('seek clamps negative position to zero', () async {
        // Arrange
        const track = MediaTrack(id: '1', title: 'Track 1', artist: 'Artist 1');
        const state = MediaState(
          currentTrack: track,
          duration: Duration(minutes: 3),
        );
        mockRepository.setCurrentState(state);

        // Act - seek to negative position
        await useCase.seek(const Duration(seconds: -10));

        // Assert - should clamp to 0
        expect(mockRepository.methodCalls, contains('seek:0'));
      });

      test('seek does not call repository when no track is loaded', () async {
        // Arrange
        const state = MediaState(currentTrack: null);
        mockRepository.setCurrentState(state);

        // Act
        await useCase.seek(const Duration(seconds: 30));

        // Assert
        expect(mockRepository.methodCalls, isNot(contains(startsWith('seek:'))));
      });
    });

    group('playlist management', () {
      test('loadPlaylist calls repository with correct parameters', () async {
        // Arrange
        const tracks = [
          MediaTrack(id: '1', title: 'Track 1', artist: 'Artist 1'),
          MediaTrack(id: '2', title: 'Track 2', artist: 'Artist 2'),
        ];

        // Act
        await useCase.loadPlaylist(tracks, initialIndex: 1, autoPlay: false);

        // Assert
        expect(mockRepository.methodCalls, contains('loadPlaylist:2:1'));
        expect(mockRepository.methodCalls, isNot(contains('play')));
      });

      test('loadPlaylist with autoPlay calls play after loading', () async {
        // Arrange
        const tracks = [
          MediaTrack(id: '1', title: 'Track 1', artist: 'Artist 1'),
        ];

        // Act
        await useCase.loadPlaylist(tracks, autoPlay: true);

        // Assert
        expect(mockRepository.methodCalls, contains('loadPlaylist:1:0'));
        expect(mockRepository.methodCalls, contains('play'));
      });

      test('loadPlaylist handles empty playlist', () async {
        // Act
        await useCase.loadPlaylist([]);

        // Assert
        expect(mockRepository.methodCalls, isEmpty);
      });

      test('playTrackAtIndex calls playTrack with correct track', () async {
        // Arrange
        const track1 = MediaTrack(id: '1', title: 'Track 1', artist: 'Artist 1');
        const track2 = MediaTrack(id: '2', title: 'Track 2', artist: 'Artist 2');
        const state = MediaState(playlist: [track1, track2]);
        mockRepository.setCurrentState(state);

        // Act
        await useCase.playTrackAtIndex(1);

        // Assert
        expect(mockRepository.methodCalls, contains('playTrack:2'));
      });

      test('playTrackAtIndex ignores invalid index', () async {
        // Arrange
        const track1 = MediaTrack(id: '1', title: 'Track 1', artist: 'Artist 1');
        const state = MediaState(playlist: [track1]);
        mockRepository.setCurrentState(state);

        // Act
        await useCase.playTrackAtIndex(5);

        // Assert
        expect(mockRepository.methodCalls, isNot(contains(startsWith('playTrack:'))));
      });
    });

    group('playlist navigation helpers', () {
      test('hasNextTrack returns correct value', () {
        // Arrange
        const track1 = MediaTrack(id: '1', title: 'Track 1', artist: 'Artist 1');
        const track2 = MediaTrack(id: '2', title: 'Track 2', artist: 'Artist 2');
        const state = MediaState(
          playlist: [track1, track2],
          currentIndex: 0,
        );
        mockRepository.setCurrentState(state);

        // Assert
        expect(useCase.hasNextTrack, isTrue);
      });

      test('hasPreviousTrack returns correct value', () {
        // Arrange
        const track1 = MediaTrack(id: '1', title: 'Track 1', artist: 'Artist 1');
        const track2 = MediaTrack(id: '2', title: 'Track 2', artist: 'Artist 2');
        const state = MediaState(
          playlist: [track1, track2],
          currentIndex: 1,
        );
        mockRepository.setCurrentState(state);

        // Assert
        expect(useCase.hasPreviousTrack, isTrue);
      });

      test('nextTrack returns correct track', () {
        // Arrange
        const track1 = MediaTrack(id: '1', title: 'Track 1', artist: 'Artist 1');
        const track2 = MediaTrack(id: '2', title: 'Track 2', artist: 'Artist 2');
        const state = MediaState(
          playlist: [track1, track2],
          currentIndex: 0,
        );
        mockRepository.setCurrentState(state);

        // Assert
        expect(useCase.nextTrack, equals(track2));
      });

      test('previousTrack returns correct track', () {
        // Arrange
        const track1 = MediaTrack(id: '1', title: 'Track 1', artist: 'Artist 1');
        const track2 = MediaTrack(id: '2', title: 'Track 2', artist: 'Artist 2');
        const state = MediaState(
          playlist: [track1, track2],
          currentIndex: 1,
        );
        mockRepository.setCurrentState(state);

        // Assert
        expect(useCase.previousTrack, equals(track1));
      });
    });

    group('error handling', () {
      test('playPause handles repository exceptions gracefully', () async {
        // Arrange
        const state = MediaState(playbackState: PlaybackState.paused);
        mockRepository.setCurrentState(state);
        mockRepository.addException(Exception('Playback failed'));

        // Act & Assert
        expect(() => useCase.playPause(), throwsException);
      });

      test('setVolume handles repository exceptions gracefully', () async {
        // Arrange
        mockRepository.addException(Exception('Volume control failed'));

        // Act & Assert
        expect(() => useCase.setVolume(0.5), throwsException);
      });

      test('seek handles repository exceptions gracefully', () async {
        // Arrange
        const track = MediaTrack(id: '1', title: 'Track 1', artist: 'Artist 1');
        const state = MediaState(
          currentTrack: track,
          duration: Duration(minutes: 3),
        );
        mockRepository.setCurrentState(state);
        mockRepository.addException(Exception('Seek failed'));

        // Act & Assert
        expect(() => useCase.seek(const Duration(seconds: 30)), throwsException);
      });

      test('loadPlaylist handles repository exceptions gracefully', () async {
        // Arrange
        const tracks = [
          MediaTrack(id: '1', title: 'Track 1', artist: 'Artist 1'),
        ];
        mockRepository.addException(Exception('Load playlist failed'));

        // Act & Assert
        expect(() => useCase.loadPlaylist(tracks), throwsException);
      });
    });

    group('edge cases', () {
      test('playPause with loading state calls play', () async {
        // Arrange
        const state = MediaState(playbackState: PlaybackState.loading);
        mockRepository.setCurrentState(state);

        // Act
        await useCase.playPause();

        // Assert
        expect(mockRepository.methodCalls, contains('play'));
      });

      test('playPause with error state calls play', () async {
        // Arrange
        const state = MediaState(playbackState: PlaybackState.error);
        mockRepository.setCurrentState(state);

        // Act
        await useCase.playPause();

        // Assert
        expect(mockRepository.methodCalls, contains('play'));
      });

      test('seek with zero duration does not call repository', () async {
        // Arrange
        const track = MediaTrack(id: '1', title: 'Track 1', artist: 'Artist 1');
        const state = MediaState(
          currentTrack: track,
          duration: Duration.zero,
        );
        mockRepository.setCurrentState(state);

        // Act
        await useCase.seek(const Duration(seconds: 30));

        // Assert
        expect(mockRepository.methodCalls, isNot(contains(startsWith('seek:'))));
      });

      test('loadPlaylist clamps invalid initialIndex', () async {
        // Arrange
        const tracks = [
          MediaTrack(id: '1', title: 'Track 1', artist: 'Artist 1'),
          MediaTrack(id: '2', title: 'Track 2', artist: 'Artist 2'),
        ];

        // Act - index beyond playlist length
        await useCase.loadPlaylist(tracks, initialIndex: 10);

        // Assert - should clamp to last valid index (1)
        expect(mockRepository.methodCalls, contains('loadPlaylist:2:1'));
      });

      test('loadPlaylist clamps negative initialIndex', () async {
        // Arrange
        const tracks = [
          MediaTrack(id: '1', title: 'Track 1', artist: 'Artist 1'),
        ];

        // Act - negative index
        await useCase.loadPlaylist(tracks, initialIndex: -5);

        // Assert - should clamp to 0
        expect(mockRepository.methodCalls, contains('loadPlaylist:1:0'));
      });

      test('playTrackAtIndex with negative index does nothing', () async {
        // Arrange
        const track1 = MediaTrack(id: '1', title: 'Track 1', artist: 'Artist 1');
        const state = MediaState(playlist: [track1]);
        mockRepository.setCurrentState(state);

        // Act
        await useCase.playTrackAtIndex(-1);

        // Assert
        expect(mockRepository.methodCalls, isNot(contains(startsWith('playTrack:'))));
      });

      test('volume controls handle extreme values correctly', () async {
        // Test volumeUp at maximum
        const maxVolumeState = MediaState(volume: 1.0);
        mockRepository.setCurrentState(maxVolumeState);
        await useCase.volumeUp();
        expect(mockRepository.methodCalls, contains('setVolume:1.0'));

        // Test volumeDown at minimum
        mockRepository.clearMethodCalls();
        const minVolumeState = MediaState(volume: 0.0);
        mockRepository.setCurrentState(minVolumeState);
        await useCase.volumeDown();
        expect(mockRepository.methodCalls, contains('setVolume:0.0'));
      });
    });

    group('stream handling', () {
      test('mediaStateStream returns repository stream', () async {
        // Arrange
        const initialState = MediaState(playbackState: PlaybackState.idle);
        const playingState = MediaState(playbackState: PlaybackState.playing);
        
        // Act
        final stream = useCase.mediaStateStream;
        final streamEvents = <MediaState>[];
        final subscription = stream.listen(streamEvents.add);
        
        // Emit states
        mockRepository.setCurrentState(initialState);
        await Future.delayed(Duration(milliseconds: 10));
        mockRepository.setCurrentState(playingState);
        await Future.delayed(Duration(milliseconds: 10));
        
        await subscription.cancel();
        
        // Assert
        expect(streamEvents, [initialState, playingState]);
      });

      test('currentState returns repository current state', () {
        // Arrange
        const state = MediaState(
          playbackState: PlaybackState.playing,
          volume: 0.8,
        );
        mockRepository.setCurrentState(state);

        // Act & Assert
        expect(useCase.currentState, equals(state));
      });
    });

    tearDown(() {
      mockRepository.dispose();
    });
  });
}