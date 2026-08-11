import 'package:core/core.dart' as core;

/// Abstract repository for media control operations
/// Follows Clean Architecture - domain layer defines the contract
abstract class MediaRepository {
  /// Stream of media state changes from all devices
  Stream<core.MediaState> get mediaStateStream;

  /// Get current media state from local device
  Future<core.MediaState> getCurrentMediaState();

  /// Load a single track for playback
  Future<void> loadTrack(core.MediaTrack track);

  /// Load a playlist for playback
  Future<void> loadPlaylist(List<core.MediaTrack> tracks, {int initialIndex = 0});

  /// Play media on local device
  Future<void> play();

  /// Pause media on local device
  Future<void> pause();

  /// Stop media on local device
  Future<void> stop();

  /// Skip to next track
  Future<void> next();

  /// Skip to previous track
  Future<void> previous();

  /// Set volume (0.0 to 1.0)
  Future<void> setVolume(double volume);

  /// Seek to specific position
  Future<void> seekTo(Duration position);

  /// Sync media control action to other devices
  Future<void> syncMediaAction(core.MediaAction action, {Map<String, dynamic>? data});

  /// Start monitoring media state changes
  Future<void> startMonitoring();

  /// Stop monitoring media state changes
  Future<void> stopMonitoring();
}