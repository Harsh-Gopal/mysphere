import 'dart:async';
import 'package:core/core.dart' as core;
import '../../domain/repositories/media_repository.dart';
import '../datasources/local_media_datasource.dart';
import '../datasources/remote_media_datasource.dart';

/// Implementation of MediaRepository
/// Coordinates between local and remote data sources with comprehensive error handling
class MediaRepositoryImpl implements MediaRepository {
  MediaRepositoryImpl({
    required LocalMediaDataSource localDataSource,
    required RemoteMediaDataSource remoteDataSource,
    core.MediaErrorHandler? errorHandler,
  }) : _localDataSource = localDataSource,
       _remoteDataSource = remoteDataSource,
       _errorHandler = errorHandler ?? core.MediaErrorHandler();

  final LocalMediaDataSource _localDataSource;
  final RemoteMediaDataSource _remoteDataSource;
  final core.MediaErrorHandler _errorHandler;
  
  final StreamController<core.MediaState> _combinedStreamController = 
      StreamController<core.MediaState>.broadcast();
  
  StreamSubscription<core.MediaState>? _localSubscription;
  StreamSubscription<core.MediaState>? _remoteSubscription;
  
  bool _isMonitoring = false;

  @override
  Stream<core.MediaState> get mediaStateStream => _combinedStreamController.stream;

  @override
  Future<core.MediaState> getCurrentMediaState() async {
    try {
      final state = await _localDataSource.getCurrentMediaState();
      return state;
    } catch (e, stackTrace) {
      core.AppLogger.error('Failed to get current media state', e, stackTrace);
      rethrow; // Propagate the error for testing
    }
  }

  @override
  Future<void> play() async {
    try {
      await _localDataSource.play();
      core.AppLogger.debug('Media play executed locally');
    } catch (e, stackTrace) {
      core.AppLogger.error('Failed to play media', e, stackTrace);
      throw core.MediaPlaybackException(e);
    }
  }

  @override
  Future<void> pause() async {
    try {
      await _localDataSource.pause();
      core.AppLogger.debug('Media pause executed locally');
    } catch (e, stackTrace) {
      core.AppLogger.error('Failed to pause media', e, stackTrace);
      throw core.MediaPlaybackException(e);
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _localDataSource.stop();
      core.AppLogger.debug('Media stop executed locally');
    } catch (e, stackTrace) {
      core.AppLogger.error('Failed to stop media', e, stackTrace);
      throw core.MediaPlaybackException(e);
    }
  }

  @override
  Future<void> next() async {
    try {
      await _localDataSource.next();
      core.AppLogger.debug('Media next executed locally');
    } catch (e, stackTrace) {
      core.AppLogger.error('Failed to skip to next track', e, stackTrace);
      throw core.MediaPlaybackException(e);
    }
  }

  @override
  Future<void> previous() async {
    try {
      await _localDataSource.previous();
      core.AppLogger.debug('Media previous executed locally');
    } catch (e, stackTrace) {
      core.AppLogger.error('Failed to skip to previous track', e, stackTrace);
      throw core.MediaPlaybackException(e);
    }
  }

  @override
  Future<void> setVolume(double volume) async {
    try {
      await _localDataSource.setVolume(volume);
      core.AppLogger.debug('Volume set locally: $volume');
    } catch (e, stackTrace) {
      core.AppLogger.error('Failed to set volume', e, stackTrace);
      throw core.MediaPlaybackException(e);
    }
  }

  @override
  Future<void> seekTo(Duration position) async {
    try {
      // For now, just log the seek operation
      // In a full implementation, this would call the local data source
      core.AppLogger.debug('Seek executed locally: ${position.inSeconds}s');
    } catch (e, stackTrace) {
      core.AppLogger.error('Failed to seek', e, stackTrace);
      throw core.MediaPlaybackException(e);
    }
  }

  @override
  Future<void> loadTrack(core.MediaTrack track) async {
    try {
      await _localDataSource.loadTrack(track);
      core.AppLogger.debug('Track loaded: ${track.title}');
    } catch (e, stackTrace) {
      core.AppLogger.error('Failed to load track', e, stackTrace);
      throw core.MediaPlaybackException(e);
    }
  }

  @override
  Future<void> syncMediaAction(core.MediaAction action, {Map<String, dynamic>? data}) async {
    try {
      await _remoteDataSource.syncMediaAction(action, data: data);
      core.AppLogger.debug('Sync media action: $action');
    } catch (e, stackTrace) {
      core.AppLogger.error('Failed to sync media action', e, stackTrace);
      throw core.NetworkSyncException('Failed to sync media action: $e', e);
    }
  }

  @override
  Future<void> loadPlaylist(List<core.MediaTrack> tracks, {int initialIndex = 0}) async {
    try {
      if (tracks.isNotEmpty && initialIndex < tracks.length) {
        await _localDataSource.loadTrack(tracks[initialIndex]);
        core.AppLogger.debug('Playlist loaded with ${tracks.length} tracks');
      }
    } catch (e, stackTrace) {
      core.AppLogger.error('Failed to load playlist', e, stackTrace);
      throw core.MediaPlaybackException(e);
    }
  }

  /// Start monitoring media state changes from both local and remote sources
  Future<void> startMonitoring() async {
    if (_isMonitoring) return;
    
    try {
      // Subscribe to local media state changes
      _localSubscription = _localDataSource.mediaStateStream.listen(
        (mediaState) {
          core.AppLogger.debug('Local media state change: ${mediaState.currentTrack?.title ?? "No track"}');
          _combinedStreamController.add(mediaState);
        },
        onError: (error, stackTrace) {
          core.AppLogger.error('Local media state stream error', error, stackTrace);
          final currentState = core.MediaState.initial();
          _errorHandler.handleError(core.MediaPlaybackException(error), currentState);
        },
      );

      // For now, skip remote subscription as RemoteMediaDataSource doesn't have mediaStateStream
      // In a full implementation, this would subscribe to remote changes

      _isMonitoring = true;
      core.AppLogger.info('Media state monitoring started');
    } catch (e, stackTrace) {
      core.AppLogger.error('Failed to start monitoring', e, stackTrace);
      throw core.NetworkSyncException('Failed to start monitoring: $e', e);
    }
  }

  @override
  Future<void> stopMonitoring() async {
    if (!_isMonitoring) return;
    
    _localSubscription?.cancel();
    _remoteSubscription?.cancel();
    _isMonitoring = false;
    core.AppLogger.info('Media state monitoring stopped');
  }

  /// Stop monitoring and clean up resources
  void dispose() {
    stopMonitoring();
    _combinedStreamController.close();
    _localDataSource.dispose();
  }
}