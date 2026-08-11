import '../models/media_state.dart';
import '../models/media_track.dart';

/// Abstract repository for media control operations
/// Defines the contract for media playback functionality
abstract class MediaRepository {
  /// Stream of media state changes
  Stream<MediaState> get mediaStateStream;
  
  /// Get current media state synchronously
  MediaState get currentState;
  
  /// Play current track or resume playback
  Future<void> play();
  
  /// Pause current playback
  Future<void> pause();
  
  /// Stop playback and reset position to 0
  Future<void> stop();
  
  /// Skip to next track in playlist
  Future<void> next();
  
  /// Skip to previous track in playlist
  Future<void> previous();
  
  /// Set volume (0.0 to 1.0)
  Future<void> setVolume(double volume);
  
  /// Seek to specific position in current track
  Future<void> seek(Duration position);
  
  /// Toggle shuffle mode
  Future<void> toggleShuffle();
  
  /// Toggle repeat mode
  Future<void> toggleRepeat();
  
  /// Get list of available tracks
  Future<List<MediaTrack>> getAvailableTracks();
  
  /// Play a specific track
  Future<void> playTrack(MediaTrack track);
  
  /// Load a playlist for playback
  Future<void> loadPlaylist(List<MediaTrack> tracks, {int initialIndex = 0});
}