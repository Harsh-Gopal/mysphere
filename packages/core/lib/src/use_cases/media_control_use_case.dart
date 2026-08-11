import '../models/media_state.dart';
import '../models/media_track.dart';
import '../repositories/media_repository.dart';

/// Use case for media control operations
/// Implements business logic for media playback control
class MediaControlUseCase {
  const MediaControlUseCase(this._repository);

  final MediaRepository _repository;

  /// Stream of media state changes
  Stream<MediaState> get mediaStateStream => _repository.mediaStateStream;
  
  /// Get current media state
  MediaState get currentState => _repository.currentState;

  /// Toggle between play and pause based on current state
  /// Requirements: 4.1, 4.2
  Future<void> playPause() async {
    final state = _repository.currentState;
    if (state.isPlaying) {
      await _repository.pause();
    } else {
      await _repository.play();
    }
  }

  /// Stop playback and reset position to 0
  /// Requirements: 4.3
  Future<void> stop() async {
    await _repository.stop();
    // Position reset is handled by the repository implementation
  }

  /// Navigate to next track in playlist
  /// Requirements: 4.4
  Future<void> next() async {
    final state = _repository.currentState;
    if (state.hasNextTrack) {
      await _repository.next();
    }
  }

  /// Navigate to previous track in playlist
  /// Requirements: 4.5
  Future<void> previous() async {
    final state = _repository.currentState;
    if (state.hasPreviousTrack) {
      await _repository.previous();
    }
  }

  /// Increase volume by 0.1 with bounds checking
  Future<void> volumeUp() async {
    final currentVolume = _repository.currentState.volume;
    final newVolume = (currentVolume + 0.1).clamp(0.0, 1.0);
    await _repository.setVolume(newVolume);
  }

  /// Decrease volume by 0.1 with bounds checking
  Future<void> volumeDown() async {
    final currentVolume = _repository.currentState.volume;
    final newVolume = (currentVolume - 0.1).clamp(0.0, 1.0);
    await _repository.setVolume(newVolume);
  }

  /// Set volume with proper bounds checking (0.0-1.0)
  /// Requirements: 4.6
  Future<void> setVolume(double volume) async {
    final clampedVolume = volume.clamp(0.0, 1.0);
    await _repository.setVolume(clampedVolume);
  }

  /// Seek to specific position in current track
  /// Requirements: 4.7
  Future<void> seek(Duration position) async {
    final state = _repository.currentState;
    if (state.currentTrack != null && state.duration > Duration.zero) {
      // Clamp position to valid range
      final clampedPosition = Duration(
        milliseconds: position.inMilliseconds.clamp(0, state.duration.inMilliseconds),
      );
      await _repository.seek(clampedPosition);
    }
  }

  /// Toggle shuffle mode
  Future<void> toggleShuffle() => _repository.toggleShuffle();

  /// Toggle repeat mode
  Future<void> toggleRepeat() => _repository.toggleRepeat();

  /// Get list of available tracks
  Future<List<MediaTrack>> getAvailableTracks() => 
      _repository.getAvailableTracks();

  /// Play a specific track
  Future<void> playTrack(MediaTrack track) => _repository.playTrack(track);

  /// Load a playlist and optionally start playing
  /// Requirements: 4.4, 4.5 (playlist support)
  Future<void> loadPlaylist(List<MediaTrack> tracks, {int initialIndex = 0, bool autoPlay = false}) async {
    if (tracks.isEmpty) return;
    
    final validIndex = initialIndex.clamp(0, tracks.length - 1);
    
    // Load the playlist through repository
    await _repository.loadPlaylist(tracks, initialIndex: validIndex);
    
    // Optionally start playing
    if (autoPlay) {
      await _repository.play();
    }
  }

  /// Play track at specific index in current playlist
  /// Requirements: 4.4, 4.5
  Future<void> playTrackAtIndex(int index) async {
    final state = _repository.currentState;
    if (index >= 0 && index < state.playlist.length) {
      final track = state.playlist[index];
      await playTrack(track);
    }
  }

  /// Check if next track is available
  bool get hasNextTrack => _repository.currentState.hasNextTrack;

  /// Check if previous track is available
  bool get hasPreviousTrack => _repository.currentState.hasPreviousTrack;

  /// Get next track without playing it
  MediaTrack? get nextTrack => _repository.currentState.nextTrack;

  /// Get previous track without playing it
  MediaTrack? get previousTrack => _repository.currentState.previousTrack;
}