import 'dart:async';
import 'package:core/core.dart';

/// A simple media repository for testing that doesn't use timers
class TestMediaRepository implements MediaRepository {
  final StreamController<MediaState> _stateController = 
      StreamController<MediaState>.broadcast();
  
  MediaState _currentState = const MediaState(
    playbackState: PlaybackState.stopped,
    volume: AppConstants.defaultVolume,
  );

  final List<MediaTrack> _mockTracks = [
    const MediaTrack(
      id: 'track1',
      title: 'Test Song 1',
      artist: 'Test Artist',
      album: 'Test Album',
      duration: Duration(minutes: 3, seconds: 45),
    ),
    const MediaTrack(
      id: 'track2',
      title: 'Test Song 2',
      artist: 'Another Artist',
      album: 'Another Album',
      duration: Duration(minutes: 4, seconds: 12),
    ),
  ];

  TestMediaRepository() {
    _currentState = MediaState(
      currentTrack: _mockTracks.first,
      playbackState: PlaybackState.stopped,
      volume: AppConstants.defaultVolume,
      duration: _mockTracks.first.duration ?? Duration.zero,
    );
    _stateController.add(_currentState);
  }

  void _updateState(MediaState newState) {
    _currentState = newState;
    _stateController.add(_currentState);
  }

  @override
  Stream<MediaState> get mediaStateStream => _stateController.stream;

  @override
  MediaState get currentState => _currentState;

  @override
  Future<void> play() async {
    _updateState(_currentState.copyWith(playbackState: PlaybackState.playing));
  }

  @override
  Future<void> pause() async {
    _updateState(_currentState.copyWith(playbackState: PlaybackState.paused));
  }

  @override
  Future<void> stop() async {
    _updateState(_currentState.copyWith(
      playbackState: PlaybackState.stopped,
      position: Duration.zero,
    ));
  }

  @override
  Future<void> next() async {
    final currentIndex = _mockTracks.indexWhere(
      (track) => track.id == _currentState.currentTrack?.id,
    );
    final nextIndex = (currentIndex + 1) % _mockTracks.length;
    final nextTrack = _mockTracks[nextIndex];
    
    _updateState(_currentState.copyWith(
      currentTrack: nextTrack,
      duration: nextTrack.duration ?? Duration.zero,
      position: Duration.zero,
    ));
  }

  @override
  Future<void> previous() async {
    final currentIndex = _mockTracks.indexWhere(
      (track) => track.id == _currentState.currentTrack?.id,
    );
    final prevIndex = currentIndex > 0 ? currentIndex - 1 : _mockTracks.length - 1;
    final prevTrack = _mockTracks[prevIndex];
    
    _updateState(_currentState.copyWith(
      currentTrack: prevTrack,
      duration: prevTrack.duration ?? Duration.zero,
      position: Duration.zero,
    ));
  }

  @override
  Future<void> setVolume(double volume) async {
    _updateState(_currentState.copyWith(volume: volume.clamp(0.0, 1.0)));
  }

  @override
  Future<void> seek(Duration position) async {
    final clampedPosition = Duration(
      milliseconds: position.inMilliseconds.clamp(0, _currentState.duration.inMilliseconds),
    );
    _updateState(_currentState.copyWith(position: clampedPosition));
  }

  @override
  Future<void> toggleShuffle() async {
    _updateState(_currentState.copyWith(
      isShuffleEnabled: !_currentState.isShuffleEnabled,
    ));
  }

  @override
  Future<void> toggleRepeat() async {
    _updateState(_currentState.copyWith(
      isRepeatEnabled: !_currentState.isRepeatEnabled,
    ));
  }

  @override
  Future<List<MediaTrack>> getAvailableTracks() async {
    return List.from(_mockTracks);
  }

  @override
  Future<void> playTrack(MediaTrack track) async {
    _updateState(_currentState.copyWith(
      currentTrack: track,
      duration: track.duration ?? Duration.zero,
      position: Duration.zero,
      playbackState: PlaybackState.playing,
    ));
  }

  @override
  Future<void> loadPlaylist(List<MediaTrack> tracks, {int initialIndex = 0}) async {
    if (tracks.isNotEmpty && initialIndex < tracks.length) {
      final track = tracks[initialIndex];
      _updateState(_currentState.copyWith(
        currentTrack: track,
        duration: track.duration ?? Duration.zero,
        position: Duration.zero,
        playlist: tracks,
        currentIndex: initialIndex,
      ));
    }
  }

  void dispose() {
    _stateController.close();
  }
}