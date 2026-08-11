import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:core/core.dart';

class RealMediaRepository implements MediaRepository {
  RealMediaRepository() {
    _initializeWithTimeout();
  }

  final AudioPlayer _audioPlayer = AudioPlayer();
  final StreamController<MediaState> _stateController = 
      StreamController<MediaState>.broadcast();
  
  MediaState _currentState = MediaState.initial();
  LoadingTimeoutHandler? _timeoutHandler;
  List<MediaTrack> _availableTracks = [];
  int _currentTrackIndex = 0;
  Timer? _positionTimer;

  Future<void> _initializeWithTimeout() async {
    // Initialize timeout handler
    _timeoutHandler = LoadingTimeoutHandler(_stateController, _currentState);
    _timeoutHandler?.startLoading();
    
    try {
      // Get cached volume
      final cachedVolume = await VolumeCacheService.instance.getCachedVolume();
      
      // Create initial state with cached volume - emit within 100ms
      _currentState = MediaState.initial(cachedVolume: cachedVolume);
      
      // Emit immediately (within 100ms requirement)
      _stateController.add(_currentState);
      _timeoutHandler?.updateCurrentState(_currentState);
      
      // Initialize player and load metadata asynchronously
      await _initializePlayer();
      await _loadTrackMetadata();
      
    } catch (e) {
      print('Error during initialization: $e');
      final errorState = MediaState.error('Initialization failed: $e');
      _currentState = errorState;
      _stateController.add(errorState);
      _timeoutHandler?.updateCurrentState(errorState);
    }
  }

  Future<void> _initializePlayer() async {
    // Listen to player state changes
    _audioPlayer.playerStateStream.listen((PlayerState state) {
      print('Player state changed: ${state.playing}, ${state.processingState}');
      final playbackState = _mapPlayerState(state);
      _updateState(_currentState.copyWith(playbackState: playbackState));
      
      // Handle completion
      if (state.processingState == ProcessingState.completed) {
        print('Track completed, advancing to next');
        next(); // Auto-advance to next track
      }
    });

    // Listen to duration changes
    _audioPlayer.durationStream.listen((Duration? duration) {
      if (duration != null) {
        print('Duration updated: ${duration.inSeconds}s');
        _updateState(_currentState.copyWith(duration: duration));
      }
    });

    // Listen to position changes
    _audioPlayer.positionStream.listen((Duration position) {
      _updateState(_currentState.copyWith(position: position));
    });

    // Start position timer for more frequent updates
    _startPositionTimer();
  }

  Future<void> _loadTrackMetadata() async {
    try {
      // Load metadata from assets
      final String metadataJson = await rootBundle.loadString('assets/sample_music/metadata.json');
      final Map<String, dynamic> metadata = json.decode(metadataJson);
      final List<dynamic> tracksData = metadata['tracks'] ?? [];
      
      _availableTracks = tracksData.map((trackData) {
        return MediaTrack(
          id: trackData['id'] ?? '',
          title: trackData['title'] ?? 'Unknown Title',
          artist: trackData['artist'] ?? 'Unknown Artist',
          album: trackData['album'] ?? 'Unknown Album',
          duration: Duration(milliseconds: trackData['duration'] ?? 0),
          filePath: 'assets/sample_music/${trackData['filename']}',
        );
      }).toList();
      
      print('✅ Loaded ${_availableTracks.length} tracks from metadata');
      
      if (_availableTracks.isNotEmpty) {
        _updateState(_currentState.copyWith(
          currentTrack: _availableTracks.first,
          duration: _availableTracks.first.duration ?? Duration.zero,
          playlist: _availableTracks,
          isInitialized: true,
        ));
      }
    } catch (e) {
      print('❌ Error loading metadata: $e');
      // Fallback to hardcoded tracks
      _availableTracks = [
        const MediaTrack(
          id: 'track1',
          title: 'Janiye',
          artist: 'Sample Artist',
          album: 'Sample Album',
          duration: Duration(minutes: 3, seconds: 45),
          filePath: 'assets/sample_music/Janiye.mp3',
        ),
        const MediaTrack(
          id: 'track2',
          title: 'Naina',
          artist: 'Another Artist',
          album: 'Another Album',
          duration: Duration(minutes: 4, seconds: 12),
          filePath: 'assets/sample_music/Naina.mp3',
        ),
        const MediaTrack(
          id: 'track3',
          title: 'SIRRA',
          artist: 'Third Artist',
          album: 'Third Album',
          duration: Duration(minutes: 2, seconds: 58),
          filePath: 'assets/sample_music/SIRRA.mp3',
        ),
      ];
      
      if (_availableTracks.isNotEmpty) {
        _updateState(_currentState.copyWith(
          currentTrack: _availableTracks.first,
          duration: _availableTracks.first.duration ?? Duration.zero,
          playlist: _availableTracks,
          isInitialized: true,
        ));
      }
      
      print('📁 Using fallback tracks: ${_availableTracks.length} tracks');
    }
  }

  PlaybackState _mapPlayerState(PlayerState playerState) {
    if (playerState.playing) {
      return PlaybackState.playing;
    } else if (playerState.processingState == ProcessingState.loading ||
               playerState.processingState == ProcessingState.buffering) {
      return PlaybackState.loading;
    } else if (playerState.processingState == ProcessingState.completed) {
      return PlaybackState.stopped;
    } else {
      return PlaybackState.paused;
    }
  }

  void _startPositionTimer() {
    _positionTimer = Timer.periodic(const Duration(milliseconds: 500), (timer) {
      if (_currentState.isPlaying) {
        // Position updates are handled by audioplayers onPositionChanged
        // This timer is just a backup for UI updates
      }
    });
  }

  void _updateState(MediaState newState) {
    _currentState = newState;
    _stateController.add(_currentState);
    _timeoutHandler?.updateCurrentState(_currentState);
  }

  @override
  Stream<MediaState> get mediaStateStream => _stateController.stream;

  @override
  MediaState get currentState => _currentState;

  @override
  Future<void> play() async {
    try {
      final currentTrack = _currentState.currentTrack;
      if (currentTrack?.filePath == null) {
        print('❌ No track or file path available');
        return;
      }

      print('🎵 Loading audio file: ${currentTrack!.filePath}');
      _updateState(_currentState.copyWith(playbackState: PlaybackState.loading));
      
      // Start loading timeout
      _timeoutHandler?.startLoading();

      // Load the audio file
      await _audioPlayer.setAsset(currentTrack.filePath!);
      
      print('▶️ Starting playback: ${currentTrack.title}');
      await _audioPlayer.play();
      
      // State will be updated automatically by the player state listener
    } catch (e) {
      print('❌ Error playing audio: $e');
      final errorState = MediaState.error('Playback failed: $e', previousState: _currentState);
      _updateState(errorState);
      
      // Fallback to mock behavior for UI demonstration
      await Future.delayed(const Duration(milliseconds: 100));
      _updateState(_currentState.copyWith(playbackState: PlaybackState.playing));
      _startMockPositionUpdates();
    }
  }

  void _startMockPositionUpdates() {
    _positionTimer?.cancel();
    _positionTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_currentState.isPlaying) {
        final newPosition = _currentState.position + const Duration(seconds: 1);
        if (newPosition >= _currentState.duration) {
          // Auto-advance to next track
          timer.cancel();
          next();
        } else {
          _updateState(_currentState.copyWith(position: newPosition));
        }
      } else {
        timer.cancel();
      }
    });
  }

  @override
  Future<void> pause() async {
    try {
      print('⏸️ Pausing playback');
      await _audioPlayer.pause();
      // State will be updated automatically by the player state listener
    } catch (e) {
      print('❌ Error pausing: $e');
      _updateState(_currentState.copyWith(playbackState: PlaybackState.paused));
    }
    _positionTimer?.cancel();
  }

  @override
  Future<void> stop() async {
    try {
      print('⏹️ Stopping playback');
      await _audioPlayer.stop();
      await _audioPlayer.seek(Duration.zero);
      // State will be updated automatically by the player state listener
    } catch (e) {
      print('❌ Error stopping: $e');
      _updateState(_currentState.copyWith(
        playbackState: PlaybackState.stopped,
        position: Duration.zero,
      ));
    }
    _positionTimer?.cancel();
  }

  @override
  Future<void> next() async {
    if (_availableTracks.isEmpty) return;
    
    final wasPlaying = _currentState.isPlaying;
    _currentTrackIndex = (_currentTrackIndex + 1) % _availableTracks.length;
    final nextTrack = _availableTracks[_currentTrackIndex];
    
    await playTrack(nextTrack);
    
    // If we weren't playing, just load the track but don't play
    if (!wasPlaying) {
      await pause();
    }
  }

  @override
  Future<void> previous() async {
    if (_availableTracks.isEmpty) return;
    
    final wasPlaying = _currentState.isPlaying;
    _currentTrackIndex = _currentTrackIndex > 0 
        ? _currentTrackIndex - 1 
        : _availableTracks.length - 1;
    final prevTrack = _availableTracks[_currentTrackIndex];
    
    await playTrack(prevTrack);
    
    // If we weren't playing, just load the track but don't play
    if (!wasPlaying) {
      await pause();
    }
  }

  @override
  Future<void> setVolume(double volume) async {
    try {
      final clampedVolume = volume.clamp(0.0, 1.0);
      await _audioPlayer.setVolume(clampedVolume);
      
      // Cache the volume
      VolumeCacheService.instance.cacheVolume(clampedVolume);
      
      _updateState(_currentState.copyWith(volume: clampedVolume));
    } catch (e) {
      print('Error setting volume: $e');
      final clampedVolume = volume.clamp(0.0, 1.0);
      VolumeCacheService.instance.cacheVolume(clampedVolume);
      _updateState(_currentState.copyWith(volume: clampedVolume));
    }
  }

  @override
  Future<void> seek(Duration position) async {
    try {
      final clampedPosition = Duration(
        milliseconds: position.inMilliseconds.clamp(0, _currentState.duration.inMilliseconds),
      );
      await _audioPlayer.seek(clampedPosition);
      _updateState(_currentState.copyWith(position: clampedPosition));
    } catch (e) {
      print('Error seeking: $e');
      _updateState(_currentState.copyWith(position: position));
    }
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
    return List.from(_availableTracks);
  }

  @override
  Future<void> playTrack(MediaTrack track) async {
    try {
      print('🎵 Switching to track: ${track.title}');
      final trackIndex = _availableTracks.indexWhere((t) => t.id == track.id);
      if (trackIndex != -1) {
        _currentTrackIndex = trackIndex;
        
        // Update state with new track
        _updateState(_currentState.copyWith(
          currentTrack: track,
          duration: track.duration ?? Duration.zero,
          position: Duration.zero,
          playbackState: PlaybackState.loading,
        ));
        
        // Load and play the new track
        if (track.filePath != null) {
          await _audioPlayer.setAsset(track.filePath!);
          await _audioPlayer.play();
          print('▶️ Now playing: ${track.title}');
        } else {
          print('❌ No file path for track: ${track.title}');
          // Fallback to mock behavior
          _updateState(_currentState.copyWith(playbackState: PlaybackState.playing));
          _startMockPositionUpdates();
        }
      }
    } catch (e) {
      print('❌ Error playing track ${track.title}: $e');
      // Fallback to mock behavior
      _updateState(_currentState.copyWith(
        currentTrack: track,
        duration: track.duration ?? Duration.zero,
        position: Duration.zero,
        playbackState: PlaybackState.playing,
      ));
      _startMockPositionUpdates();
    }
  }

  @override
  Future<void> loadPlaylist(List<MediaTrack> tracks, {int initialIndex = 0}) async {
    if (tracks.isEmpty) return;
    
    try {
      print('📋 Loading playlist with ${tracks.length} tracks');
      
      // Update available tracks
      _availableTracks = List.from(tracks);
      
      // Set initial track index
      _currentTrackIndex = initialIndex.clamp(0, tracks.length - 1);
      final initialTrack = tracks[_currentTrackIndex];
      
      // Update state with new playlist and initial track
      _updateState(_currentState.copyWith(
        playlist: _availableTracks,
        currentTrack: initialTrack,
        currentIndex: _currentTrackIndex,
        duration: initialTrack.duration ?? Duration.zero,
        position: Duration.zero,
        playbackState: PlaybackState.stopped,
      ));
      
      // Preload the initial track
      if (initialTrack.filePath != null) {
        await _audioPlayer.setAsset(initialTrack.filePath!);
        print('✅ Playlist loaded, ready to play: ${initialTrack.title}');
      }
      
    } catch (e) {
      print('❌ Error loading playlist: $e');
      // Still update the state with the playlist for fallback behavior
      _availableTracks = List.from(tracks);
      _currentTrackIndex = initialIndex.clamp(0, tracks.length - 1);
      
      _updateState(_currentState.copyWith(
        playlist: _availableTracks,
        currentTrack: tracks[_currentTrackIndex],
        currentIndex: _currentTrackIndex,
        duration: tracks[_currentTrackIndex].duration ?? Duration.zero,
        position: Duration.zero,
        playbackState: PlaybackState.stopped,
      ));
    }
  }

  void dispose() {
    _positionTimer?.cancel();
    _timeoutHandler?.dispose();
    _audioPlayer.dispose();
    _stateController.close();
  }
}