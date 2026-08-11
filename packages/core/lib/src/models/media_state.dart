import 'package:equatable/equatable.dart';
import 'media_track.dart';

enum PlaybackState {
  playing,
  paused,
  stopped,
  loading,
  idle,
  error,
}

class MediaState extends Equatable {
  const MediaState({
    this.currentTrack,
    this.playbackState = PlaybackState.idle,
    this.volume = 0.5,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.isShuffleEnabled = false,
    this.isRepeatEnabled = false,
    this.playlist = const [],
    this.currentIndex = 0,
    this.lastError,
    this.isInitialized = false,
  });

  final MediaTrack? currentTrack;
  final PlaybackState playbackState;
  final double volume;
  final Duration position;
  final Duration duration;
  final bool isShuffleEnabled;
  final bool isRepeatEnabled;
  final List<MediaTrack> playlist;
  final int currentIndex;
  final String? lastError;
  final bool isInitialized;

  bool get isPlaying => playbackState == PlaybackState.playing;
  bool get isPaused => playbackState == PlaybackState.paused;
  bool get isStopped => playbackState == PlaybackState.stopped;
  bool get isLoading => playbackState == PlaybackState.loading;
  bool get isIdle => playbackState == PlaybackState.idle;
  bool get hasError => playbackState == PlaybackState.error || lastError != null;
  
  /// Whether the state represents a recoverable error
  bool get hasRecoverableError => hasError && lastError != null;
  
  /// Whether the media system is ready for user interaction
  bool get isReady => isInitialized && !isLoading && !hasError;
  
  // Computed properties for playlist navigation
  bool get hasNextTrack => currentIndex < playlist.length - 1;
  bool get hasPreviousTrack => currentIndex > 0;
  MediaTrack? get nextTrack => hasNextTrack ? playlist[currentIndex + 1] : null;
  MediaTrack? get previousTrack => hasPreviousTrack ? playlist[currentIndex - 1] : null;

  MediaState copyWith({
    MediaTrack? currentTrack,
    PlaybackState? playbackState,
    double? volume,
    Duration? position,
    Duration? duration,
    bool? isShuffleEnabled,
    bool? isRepeatEnabled,
    List<MediaTrack>? playlist,
    int? currentIndex,
    String? lastError,
    bool? isInitialized,
  }) {
    return MediaState(
      currentTrack: currentTrack ?? this.currentTrack,
      playbackState: playbackState ?? this.playbackState,
      volume: volume ?? this.volume,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      isShuffleEnabled: isShuffleEnabled ?? this.isShuffleEnabled,
      isRepeatEnabled: isRepeatEnabled ?? this.isRepeatEnabled,
      playlist: playlist ?? this.playlist,
      currentIndex: currentIndex ?? this.currentIndex,
      lastError: lastError ?? this.lastError,
      isInitialized: isInitialized ?? this.isInitialized,
    );
  }

  @override
  List<Object?> get props => [
        currentTrack,
        playbackState,
        volume,
        position,
        duration,
        isShuffleEnabled,
        isRepeatEnabled,
        playlist,
        currentIndex,
        lastError,
        isInitialized,
      ];
  
  // Factory constructor for immediate initialization
  factory MediaState.initial({double? cachedVolume}) {
    return MediaState(
      playbackState: PlaybackState.idle,
      volume: cachedVolume ?? 0.5,
      isInitialized: true,
    );
  }
  
  // Factory constructor for error state
  factory MediaState.error(String error, {MediaState? previousState}) {
    return MediaState(
      currentTrack: previousState?.currentTrack,
      playbackState: PlaybackState.error,
      volume: previousState?.volume ?? 0.5,
      position: previousState?.position ?? Duration.zero,
      duration: previousState?.duration ?? Duration.zero,
      isShuffleEnabled: previousState?.isShuffleEnabled ?? false,
      isRepeatEnabled: previousState?.isRepeatEnabled ?? false,
      playlist: previousState?.playlist ?? const [],
      currentIndex: previousState?.currentIndex ?? 0,
      lastError: error,
      isInitialized: previousState?.isInitialized ?? false,
    );
  }
  
  /// Factory constructor for loading state
  factory MediaState.loading({MediaState? previousState}) {
    return MediaState(
      currentTrack: previousState?.currentTrack,
      playbackState: PlaybackState.loading,
      volume: previousState?.volume ?? 0.5,
      position: previousState?.position ?? Duration.zero,
      duration: previousState?.duration ?? Duration.zero,
      isShuffleEnabled: previousState?.isShuffleEnabled ?? false,
      isRepeatEnabled: previousState?.isRepeatEnabled ?? false,
      playlist: previousState?.playlist ?? const [],
      currentIndex: previousState?.currentIndex ?? 0,
      lastError: null, // Clear error when loading
      isInitialized: previousState?.isInitialized ?? false,
    );
  }
  
  /// Clear error state while preserving other properties
  MediaState clearError() {
    return copyWith(
      lastError: null,
      playbackState: hasError && playbackState == PlaybackState.error 
          ? PlaybackState.idle 
          : playbackState,
    );
  }
}