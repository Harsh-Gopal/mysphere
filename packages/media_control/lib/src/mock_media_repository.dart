import 'dart:async';
import 'package:core/core.dart' as core;
import 'domain/repositories/media_repository.dart';

class MockMediaRepository implements MediaRepository {
  MockMediaRepository() {
    _initializeSync();
  }

  final StreamController<core.MediaState> _stateController = 
      StreamController<core.MediaState>.broadcast();
  
  core.MediaState _currentState = core.MediaState.initial();
  core.LoadingTimeoutHandler? _timeoutHandler;
  Timer? _positionTimer;

  final List<core.MediaTrack> _mockTracks = [
    const core.MediaTrack(
      id: 'track1',
      title: 'Janiye',
      artist: 'Sample Artist',
      album: 'Sample Album',
      duration: Duration(minutes: 3, seconds: 45),
    ),
    const core.MediaTrack(
      id: 'track2',
      title: 'Naina',
      artist: 'Another Artist',
      album: 'Another Album',
      duration: Duration(minutes: 4, seconds: 12),
    ),
    const core.MediaTrack(
      id: 'track3',
      title: 'SIRRA',
      artist: 'Third Artist',
      album: 'Third Album',
      duration: Duration(minutes: 2, seconds: 58),
    ),
  ];

  void _initializeSync() {
    // Initialize timeout handler
    _timeoutHandler = core.LoadingTimeoutHandler(_stateController, _currentState);
    
    // Create initial state with default volume for tests
    _currentState = core.MediaState.initial(cachedVolume: 0.5).copyWith(
      currentTrack: _mockTracks.first,
      duration: _mockTracks.first.duration ?? Duration.zero,
      playlist: _mockTracks,
    );
    
    // Emit immediately
    _stateController.add(_currentState);
    _timeoutHandler?.updateCurrentState(_currentState);
    
    print('MockMediaRepository initialized with track: ${_mockTracks.first.title}');
    _startPositionTimer();
  }

  void _startPositionTimer() {
    _positionTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_currentState.playbackState == core.PlaybackState.playing) {
        final newPosition = _currentState.position + const Duration(seconds: 1);
        if (newPosition >= _currentState.duration) {
          // Auto-advance to next track
          next();
        } else {
          _updateState(_currentState.copyWith(position: newPosition));
        }
      }
    });
  }

  void _updateState(core.MediaState newState) {
    _currentState = newState;
    _stateController.add(_currentState);
    _timeoutHandler?.updateCurrentState(_currentState);
  }

  @override
  Stream<core.MediaState> get mediaStateStream => _stateController.stream;

  @override
  Future<core.MediaState> getCurrentMediaState() async => _currentState;

  @override
  Future<void> play() async {
    await Future.delayed(const Duration(milliseconds: 100)); // Simulate delay
    _updateState(_currentState.copyWith(playbackState: core.PlaybackState.playing));
  }

  @override
  Future<void> pause() async {
    await Future.delayed(const Duration(milliseconds: 100));
    _updateState(_currentState.copyWith(playbackState: core.PlaybackState.paused));
  }

  @override
  Future<void> stop() async {
    await Future.delayed(const Duration(milliseconds: 100));
    _updateState(_currentState.copyWith(
      playbackState: core.PlaybackState.stopped,
      position: Duration.zero,
    ));
  }

  @override
  Future<void> next() async {
    await Future.delayed(const Duration(milliseconds: 100));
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
    await Future.delayed(const Duration(milliseconds: 100));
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
    await Future.delayed(const Duration(milliseconds: 50));
    final clampedVolume = volume.clamp(0.0, 1.0);
    
    // Cache the volume
    core.VolumeCacheService.instance.cacheVolume(clampedVolume);
    
    _updateState(_currentState.copyWith(volume: clampedVolume));
  }

  @override
  Future<void> seekTo(Duration position) async {
    await Future.delayed(const Duration(milliseconds: 50));
    final clampedPosition = Duration(
      milliseconds: position.inMilliseconds.clamp(0, _currentState.duration.inMilliseconds),
    );
    _updateState(_currentState.copyWith(position: clampedPosition));
  }

  @override
  Future<void> loadTrack(core.MediaTrack track) async {
    await Future.delayed(const Duration(milliseconds: 100));
    _updateState(_currentState.copyWith(
      currentTrack: track,
      duration: track.duration ?? Duration.zero,
      position: Duration.zero,
      playbackState: core.PlaybackState.paused,
    ));
  }

  @override
  Future<void> loadPlaylist(List<core.MediaTrack> tracks, {int initialIndex = 0}) async {
    await Future.delayed(const Duration(milliseconds: 100));
    final track = tracks.isNotEmpty ? tracks[initialIndex] : null;
    _updateState(_currentState.copyWith(
      playlist: tracks,
      currentIndex: initialIndex,
      currentTrack: track,
      duration: track?.duration ?? Duration.zero,
      position: Duration.zero,
      playbackState: core.PlaybackState.paused,
    ));
  }

  @override
  Future<void> syncMediaAction(core.MediaAction action, {Map<String, dynamic>? data}) async {
    // Mock implementation - just log the action
    print('Mock sync media action: $action with data: $data');
    await Future.delayed(const Duration(milliseconds: 50));
  }

  @override
  Future<void> startMonitoring() async {
    print('Mock start monitoring');
    await Future.delayed(const Duration(milliseconds: 50));
  }

  @override
  Future<void> stopMonitoring() async {
    print('Mock stop monitoring');
    await Future.delayed(const Duration(milliseconds: 50));
  }

  // Add missing methods for tests
  core.MediaState get currentState => _currentState;

  Future<void> toggleShuffle() async {
    await Future.delayed(const Duration(milliseconds: 50));
    _updateState(_currentState.copyWith(
      isShuffleEnabled: !_currentState.isShuffleEnabled,
    ));
  }

  Future<void> toggleRepeat() async {
    await Future.delayed(const Duration(milliseconds: 50));
    _updateState(_currentState.copyWith(
      isRepeatEnabled: !_currentState.isRepeatEnabled,
    ));
  }

  Future<List<core.MediaTrack>> getAvailableTracks() async {
    await Future.delayed(const Duration(milliseconds: 50));
    return _mockTracks;
  }

  Future<void> playTrack(core.MediaTrack track) async {
    await loadTrack(track);
    await play();
  }

  void dispose() {
    _positionTimer?.cancel();
    _timeoutHandler?.dispose();
    _stateController.close();
  }
}