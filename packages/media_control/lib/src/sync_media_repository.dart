import 'dart:async';
import 'package:core/core.dart';
import 'real_media_repository.dart';

class SyncMediaRepository implements MediaRepository {
  SyncMediaRepository({
    required MediaRepository localRepository,
    required SyncService syncService,
  }) : _localRepository = localRepository,
       _syncService = syncService {
    _initializeSync();
  }

  final MediaRepository _localRepository;
  final SyncService _syncService;
  late final StreamSubscription _syncSubscription;
  
  bool _isProcessingRemoteEvent = false;

  void _initializeSync() {
    // Connect to sync service
    _syncService.connect();
    
    // Listen for remote sync events
    _syncSubscription = _syncService.syncEventStream.listen(_handleSyncEvent);
    
    // Listen for local state changes and broadcast them
    _localRepository.mediaStateStream.listen((state) {
      if (!_isProcessingRemoteEvent) {
        _syncService.broadcastMediaState(state);
      }
    });
  }

  Future<void> _handleSyncEvent(MediaSyncEvent event) async {
    _isProcessingRemoteEvent = true;
    
    try {
      switch (event.type) {
        case MediaSyncEventType.play:
          await _localRepository.play();
          break;
        case MediaSyncEventType.pause:
          await _localRepository.pause();
          break;
        case MediaSyncEventType.stop:
          await _localRepository.stop();
          break;
        case MediaSyncEventType.next:
          await _localRepository.next();
          break;
        case MediaSyncEventType.previous:
          await _localRepository.previous();
          break;
        case MediaSyncEventType.volumeChange:
          final volume = event.data['volume'] as double?;
          if (volume != null) {
            await _localRepository.setVolume(volume);
          }
          break;
        case MediaSyncEventType.seek:
          final position = event.data['position'] as int?;
          if (position != null) {
            await _localRepository.seek(Duration(milliseconds: position));
          }
          break;
        case MediaSyncEventType.trackChange:
          final trackData = event.data['currentTrack'] as Map<String, dynamic>?;
          if (trackData != null) {
            final track = MediaTrack(
              id: trackData['id'] as String,
              title: trackData['title'] as String,
              artist: trackData['artist'] as String,
              album: trackData['album'] as String?,
            );
            await _localRepository.playTrack(track);
          }
          break;
        default:
          break;
      }
    } catch (e) {
      print('❌ Failed to handle sync event: $e');
    } finally {
      _isProcessingRemoteEvent = false;
    }
  }

  // Delegate all methods to local repository
  @override
  Stream<MediaState> get mediaStateStream => _localRepository.mediaStateStream;

  @override
  MediaState get currentState => _localRepository.currentState;

  @override
  Future<void> play() => _localRepository.play();

  @override
  Future<void> pause() => _localRepository.pause();

  @override
  Future<void> stop() => _localRepository.stop();

  @override
  Future<void> next() => _localRepository.next();

  @override
  Future<void> previous() => _localRepository.previous();

  @override
  Future<void> setVolume(double volume) => _localRepository.setVolume(volume);

  @override
  Future<void> seek(Duration position) => _localRepository.seek(position);

  @override
  Future<void> toggleShuffle() => _localRepository.toggleShuffle();

  @override
  Future<void> toggleRepeat() => _localRepository.toggleRepeat();

  @override
  Future<List<MediaTrack>> getAvailableTracks() => 
      _localRepository.getAvailableTracks();

  @override
  Future<void> playTrack(MediaTrack track) => _localRepository.playTrack(track);

  @override
  Future<void> loadPlaylist(List<MediaTrack> tracks, {int initialIndex = 0}) => 
      _localRepository.loadPlaylist(tracks, initialIndex: initialIndex);

  void dispose() {
    _syncSubscription.cancel();
    _syncService.disconnect();
    if (_localRepository is RealMediaRepository) {
      (_localRepository as RealMediaRepository).dispose();
    }
  }
}