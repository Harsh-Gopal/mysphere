import 'dart:async';
import 'package:core/core.dart' as core;
import 'domain/repositories/media_repository.dart' as media_control;

/// Bridge repository that adapts media_control.MediaRepository to core.MediaRepository
/// This allows the app to use the core interface while leveraging media_control implementation
class BridgeMediaRepository implements core.MediaRepository {
  final media_control.MediaRepository _mediaControlRepository;
  
  BridgeMediaRepository(this._mediaControlRepository);

  @override
  Stream<core.MediaState> get mediaStateStream => _mediaControlRepository.mediaStateStream;

  @override
  core.MediaState get currentState {
    // This is a synchronous getter, but the media_control repository has async getCurrentMediaState
    // We'll need to cache the current state or throw an error
    throw UnimplementedError('Use mediaStateStream instead of currentState getter');
  }

  @override
  Future<void> play() => _mediaControlRepository.play();

  @override
  Future<void> pause() => _mediaControlRepository.pause();

  @override
  Future<void> stop() => _mediaControlRepository.stop();

  @override
  Future<void> next() => _mediaControlRepository.next();

  @override
  Future<void> previous() => _mediaControlRepository.previous();

  @override
  Future<void> setVolume(double volume) => _mediaControlRepository.setVolume(volume);

  @override
  Future<void> seek(Duration position) => _mediaControlRepository.seekTo(position);

  @override
  Future<void> toggleShuffle() async {
    // Not implemented in media_control repository, so we'll just log it
    print('Toggle shuffle not implemented in media_control repository');
  }

  @override
  Future<void> toggleRepeat() async {
    // Not implemented in media_control repository, so we'll just log it
    print('Toggle repeat not implemented in media_control repository');
  }

  @override
  Future<List<core.MediaTrack>> getAvailableTracks() async {
    // Get the current state to access the playlist
    final state = await _mediaControlRepository.getCurrentMediaState();
    return state.playlist;
  }

  @override
  Future<void> playTrack(core.MediaTrack track) async {
    await _mediaControlRepository.loadTrack(track);
    await _mediaControlRepository.play();
  }

  @override
  Future<void> loadPlaylist(List<core.MediaTrack> tracks, {int initialIndex = 0}) async {
    await _mediaControlRepository.loadPlaylist(tracks, initialIndex: initialIndex);
  }
}