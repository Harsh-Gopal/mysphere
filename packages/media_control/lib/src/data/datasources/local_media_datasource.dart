import 'dart:async';
import 'package:just_audio/just_audio.dart';
import 'package:core/core.dart' as core;

/// Local data source for media control operations
/// Handles real audio playback using just_audio
abstract class LocalMediaDataSource {
  Stream<core.MediaState> get mediaStateStream;
  Future<core.MediaState> getCurrentMediaState();
  Future<void> play();
  Future<void> pause();
  Future<void> stop();
  Future<void> next();
  Future<void> previous();
  Future<void> setVolume(double volume);
  Future<void> seekTo(Duration position);
  Future<void> loadTrack(core.MediaTrack track);
  Future<void> loadPlaylist(List<core.MediaTrack> tracks, {int initialIndex = 0});
  void dispose();
}

class LocalMediaDataSourceImpl implements LocalMediaDataSource {
  LocalMediaDataSourceImpl() {
    _initializePlayer();
    _loadSampleTracks();
    _emitInitialState();
  }

  late final AudioPlayer _player;
  final StreamController<core.MediaState> _stateController = StreamController<core.MediaState>.broadcast();
  final List<core.MediaTrack> _sampleTracks = [];
  
  core.MediaState _currentState = core.MediaState.initial();
  List<StreamSubscription> _subscriptions = [];

  @override
  Stream<core.MediaState> get mediaStateStream => _stateController.stream;

  void _initializePlayer() {
    _player = AudioPlayer();
    _setupPlayerListeners();
    core.AppLogger.debug('AudioPlayer initialized');
  }

  void _setupPlayerListeners() {
    // Listen to player state changes
    _subscriptions.add(
      _player.playerStateStream.listen(_onPlayerStateChanged),
    );

    // Listen to position changes
    _subscriptions.add(
      _player.positionStream.listen(_onPositionChanged),
    );

    // Listen to duration changes
    _subscriptions.add(
      _player.durationStream.listen(_onDurationChanged),
    );

    // Listen to playback events for error handling
    _subscriptions.add(
      _player.playbackEventStream.listen(
        _onPlaybackEvent,
        onError: _onPlaybackError,
      ),
    );
  }

  void _onPlayerStateChanged(PlayerState playerState) {
    final playbackState = _mapPlayerStateToPlaybackState(playerState);
    _updateState(playbackState: playbackState);
  }

  void _onPositionChanged(Duration position) {
    _updateState(position: position);
  }

  void _onDurationChanged(Duration? duration) {
    if (duration != null) {
      _updateState(duration: duration);
    }
  }

  void _onPlaybackEvent(PlaybackEvent event) {
    // Handle playback events if needed
    core.AppLogger.debug('Playback event: ${event.processingState}');
  }

  void _onPlaybackError(Object error, StackTrace stackTrace) {
    core.AppLogger.error('Playback error', error, stackTrace);
    _updateState(
      playbackState: core.PlaybackState.error,
      lastError: error.toString(),
    );
  }

  core.PlaybackState _mapPlayerStateToPlaybackState(PlayerState playerState) {
    if (playerState.processingState == ProcessingState.loading) {
      return core.PlaybackState.loading;
    }
    
    if (playerState.playing) {
      return core.PlaybackState.playing;
    } else {
      if (playerState.processingState == ProcessingState.completed) {
        return core.PlaybackState.stopped;
      }
      // If we haven't loaded anything yet, stay idle
      if (playerState.processingState == ProcessingState.idle) {
        return core.PlaybackState.idle;
      }
      return core.PlaybackState.paused;
    }
  }

  void _updateState({
    core.MediaTrack? currentTrack,
    core.PlaybackState? playbackState,
    double? volume,
    Duration? position,
    Duration? duration,
    List<core.MediaTrack>? playlist,
    int? currentIndex,
    String? lastError,
  }) {
    _currentState = _currentState.copyWith(
      currentTrack: currentTrack,
      playbackState: playbackState,
      volume: volume,
      position: position,
      duration: duration,
      playlist: playlist,
      currentIndex: currentIndex,
      lastError: lastError,
    );
    
    if (!_stateController.isClosed) {
      _stateController.add(_currentState);
    }
  }

  Future<void> _loadSampleTracks() async {
    try {
      // Load sample tracks with metadata extraction
      final tracks = await core.AssetLoader.loadSampleTracksWithMetadata();
      
      _sampleTracks.addAll(tracks);
      _updateState(playlist: List.from(_sampleTracks));
      
      core.AppLogger.info('Loaded ${_sampleTracks.length} sample tracks with metadata');
      
      // Log metadata quality for debugging
      for (final track in tracks) {
        final quality = core.MetadataExtractionService().getMetadataQuality(track);
        core.AppLogger.debug('Track: ${track.title} - Metadata quality: ${(quality * 100).toInt()}%');
      }
    } catch (e, stackTrace) {
      core.AppLogger.error('Failed to load sample tracks', e, stackTrace);
      
      // Fallback to simple loading without metadata extraction
      try {
        final fallbackTracks = await core.AssetLoader.loadSampleTracks();
        _sampleTracks.addAll(fallbackTracks);
        _updateState(playlist: List.from(_sampleTracks));
        core.AppLogger.info('Loaded ${_sampleTracks.length} sample tracks (fallback mode)');
      } catch (fallbackError, fallbackStackTrace) {
        core.AppLogger.error('Failed to load sample tracks even in fallback mode', fallbackError, fallbackStackTrace);
      }
    }
  }

  void _emitInitialState() {
    // Emit initial state within 100ms as per requirements
    Timer(const Duration(milliseconds: 50), () {
      if (!_stateController.isClosed) {
        _stateController.add(_currentState);
        core.AppLogger.debug('Initial state emitted');
      }
    });
  }

  @override
  Future<core.MediaState> getCurrentMediaState() async {
    return _currentState;
  }

  @override
  Future<void> loadTrack(core.MediaTrack track) async {
    try {
      _updateState(playbackState: core.PlaybackState.loading);
      
      // If track doesn't have extracted metadata, try to extract it
      core.MediaTrack trackWithMetadata = track;
      if (!track.hasExtractedMetadata) {
        try {
          final metadataService = core.MetadataExtractionService();
          trackWithMetadata = await metadataService.extractMetadata(
            id: track.id,
            assetPath: track.assetPath,
            filePath: track.filePath,
          );
          core.AppLogger.debug('Extracted metadata for track: ${trackWithMetadata.title}');
        } catch (metadataError) {
          core.AppLogger.warning('Failed to extract metadata for track: ${track.title}', metadataError);
          // Continue with original track if metadata extraction fails
        }
      }
      
      AudioSource audioSource;
      if (trackWithMetadata.assetPath != null) {
        audioSource = AudioSource.asset(trackWithMetadata.assetPath!);
      } else if (trackWithMetadata.filePath != null) {
        audioSource = AudioSource.file(trackWithMetadata.filePath!);
      } else {
        throw Exception('Track has no valid audio source');
      }

      await _player.setAudioSource(audioSource);
      
      _updateState(
        currentTrack: trackWithMetadata,
        playbackState: core.PlaybackState.paused,
        position: Duration.zero,
      );
      
      core.AppLogger.info('Loaded track: ${trackWithMetadata.title} by ${trackWithMetadata.artist}');
    } catch (e, stackTrace) {
      core.AppLogger.error('Failed to load track: ${track.title}', e, stackTrace);
      _updateState(
        playbackState: core.PlaybackState.error,
        lastError: 'Failed to load track: ${e.toString()}',
      );
      rethrow;
    }
  }

  @override
  Future<void> loadPlaylist(List<core.MediaTrack> tracks, {int initialIndex = 0}) async {
    try {
      _updateState(playbackState: core.PlaybackState.loading);
      
      final audioSources = tracks.map((track) {
        if (track.assetPath != null) {
          return AudioSource.asset(track.assetPath!);
        } else if (track.filePath != null) {
          return AudioSource.file(track.filePath!);
        } else {
          throw Exception('Track ${track.title} has no valid audio source');
        }
      }).toList();

      final playlist = ConcatenatingAudioSource(children: audioSources);
      await _player.setAudioSource(playlist, initialIndex: initialIndex);
      
      _updateState(
        playlist: tracks,
        currentIndex: initialIndex,
        currentTrack: tracks.isNotEmpty ? tracks[initialIndex] : null,
        playbackState: core.PlaybackState.paused,
        position: Duration.zero,
      );
      
      core.AppLogger.info('Loaded playlist with ${tracks.length} tracks');
    } catch (e, stackTrace) {
      core.AppLogger.error('Failed to load playlist', e, stackTrace);
      _updateState(
        playbackState: core.PlaybackState.error,
        lastError: 'Failed to load playlist: ${e.toString()}',
      );
      rethrow;
    }
  }

  @override
  Future<void> play() async {
    try {
      await _player.play();
      core.AppLogger.debug('Play command executed');
    } catch (e, stackTrace) {
      core.AppLogger.error('Failed to play', e, stackTrace);
      _updateState(
        playbackState: core.PlaybackState.error,
        lastError: 'Failed to play: ${e.toString()}',
      );
      rethrow;
    }
  }

  @override
  Future<void> pause() async {
    try {
      await _player.pause();
      core.AppLogger.debug('Pause command executed');
    } catch (e, stackTrace) {
      core.AppLogger.error('Failed to pause', e, stackTrace);
      rethrow;
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _player.stop();
      await _player.seek(Duration.zero);
      core.AppLogger.debug('Stop command executed');
    } catch (e, stackTrace) {
      core.AppLogger.error('Failed to stop', e, stackTrace);
      rethrow;
    }
  }

  @override
  Future<void> next() async {
    try {
      if (_player.hasNext) {
        await _player.seekToNext();
        final newIndex = (_currentState.currentIndex + 1).clamp(0, _currentState.playlist.length - 1);
        _updateState(
          currentIndex: newIndex,
          currentTrack: _currentState.playlist.isNotEmpty ? _currentState.playlist[newIndex] : null,
        );
        core.AppLogger.debug('Next track command executed');
      }
    } catch (e, stackTrace) {
      core.AppLogger.error('Failed to skip to next track', e, stackTrace);
      rethrow;
    }
  }

  @override
  Future<void> previous() async {
    try {
      if (_player.hasPrevious) {
        await _player.seekToPrevious();
        final newIndex = (_currentState.currentIndex - 1).clamp(0, _currentState.playlist.length - 1);
        _updateState(
          currentIndex: newIndex,
          currentTrack: _currentState.playlist.isNotEmpty ? _currentState.playlist[newIndex] : null,
        );
        core.AppLogger.debug('Previous track command executed');
      }
    } catch (e, stackTrace) {
      core.AppLogger.error('Failed to skip to previous track', e, stackTrace);
      rethrow;
    }
  }

  @override
  Future<void> setVolume(double volume) async {
    try {
      final clampedVolume = volume.clamp(0.0, 1.0);
      await _player.setVolume(clampedVolume);
      _updateState(volume: clampedVolume);
      core.AppLogger.debug('Volume set to: $clampedVolume');
    } catch (e, stackTrace) {
      core.AppLogger.error('Failed to set volume', e, stackTrace);
      rethrow;
    }
  }

  @override
  Future<void> seekTo(Duration position) async {
    try {
      await _player.seek(position);
      core.AppLogger.debug('Seek to: ${position.inMilliseconds}ms');
    } catch (e, stackTrace) {
      core.AppLogger.error('Failed to seek', e, stackTrace);
      rethrow;
    }
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _subscriptions.clear();
    _stateController.close();
    _player.dispose();
    core.AppLogger.debug('LocalMediaDataSource disposed');
  }
}