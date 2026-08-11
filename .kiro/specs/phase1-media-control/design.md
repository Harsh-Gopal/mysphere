# Design Document

## Overview

The Phase 1 Media Control system implements a robust, real-time media player that eliminates infinite loading states and provides immediate user feedback. The design leverages the existing Clean Architecture with Domain/Data/Presentation layers, using Riverpod for state management and just_audio for cross-platform audio playback.

The system addresses the critical infinite loading issue by implementing immediate state initialization and proper error handling, ensuring users always have a responsive interface.

## Architecture

### High-Level Architecture

```mermaid
graph TB
    UI[Presentation Layer] --> UC[Use Cases]
    UC --> DR[Domain Repository]
    DR --> |Implementation| LDS[LocalMediaDataSource]
    DR --> |Implementation| RDS[RemoteMediaDataSource - Stubbed]
    LDS --> JA[just_audio Package]
    LDS --> PC[Platform Channels]
    PC --> |macOS| AS[AppleScript/AVFoundation]
    PC --> |Windows| W32[Win32/UWP]
    PC --> |Android| MS[MediaSession/ExoPlayer]
    
    subgraph "State Management"
        RP[Riverpod Providers]
        MS_STREAM[MediaState Stream]
    end
    
    UI --> RP
    UC --> MS_STREAM
```

### State Flow Architecture

```mermaid
stateDiagram-v2
    [*] --> Idle: App Launch (100ms)
    Idle --> Loading: User Action
    Loading --> Playing: Success
    Loading --> Paused: Success (Paused)
    Loading --> Error: Failure
    Playing --> Paused: Pause
    Paused --> Playing: Resume
    Playing --> Idle: Stop
    Paused --> Idle: Stop
    Error --> Idle: Retry
    
    note right of Idle: Default volume from cache/system
    note right of Loading: Max 500ms, then fallback
    note right of Error: Show retry option
```

## Components and Interfaces

### 1. Enhanced LocalMediaDataSource

**Purpose**: Replace mock implementation with real just_audio integration

**Key Responsibilities**:
- Initialize just_audio player immediately on construction
- Load and parse sample audio files from assets
- Extract ID3 metadata with filename fallback
- Provide real-time position updates
- Handle platform-specific audio session management

**Implementation Details**:
```dart
class LocalMediaDataSource implements MediaDataSource {
  final AudioPlayer _player;
  final StreamController<MediaState> _stateController;
  final List<MediaTrack> _sampleTracks;
  
  // Initialize with immediate idle state
  LocalMediaDataSource() {
    _initializePlayer();
    _loadSampleTracks();
    _emitInitialState(); // Emit within 100ms
  }
}
```

### 2. Asset Management System

**Purpose**: Manage sample audio files and metadata extraction

**Sample Tracks**:
- `assets/sample_music/Janiye.mp3`
- `assets/sample_music/Naina.mp3` 
- `assets/sample_music/SIRRA.mp3`
- `assets/sample_music/track2.mp3`
- `assets/sample_music/track3.mp3`

**Metadata Extraction Strategy**:
1. Attempt ID3 tag reading using just_audio metadata
2. Fallback to filename parsing for title
3. Default values for missing artist/album
4. Duration extraction from audio file

### 3. State Management Enhancement

**MediaState Initialization**:
```dart
// Initial state - emitted immediately
const MediaState.initial() : MediaState(
  currentTrack: null,
  playbackState: PlaybackState.stopped,
  volume: _getCachedVolume(), // From SharedPreferences
  position: Duration.zero,
  duration: Duration.zero,
);
```

**Provider Architecture**:
```dart
final mediaRepositoryProvider = Provider<MediaRepository>((ref) {
  return MediaRepositoryImpl(
    localDataSource: LocalMediaDataSource(),
    remoteDataSource: RemoteMediaDataSource(), // Stubbed
  );
});

final mediaStateProvider = StreamProvider<MediaState>((ref) {
  final repository = ref.watch(mediaRepositoryProvider);
  return repository.mediaStateStream;
});
```

### 4. Platform Channel Integration

**Contract Definition**:
```dart
abstract class MediaPlatformChannel {
  Future<void> initializeAudioSession();
  Future<Map<String, dynamic>> getSystemVolume();
  Future<void> setSystemVolume(double volume);
  Stream<Map<String, dynamic>> getAudioSessionEvents();
}
```

**Platform Implementations**:
- **macOS**: AVAudioSession integration via MethodChannel
- **Windows**: Windows Audio Session API via MethodChannel  
- **Android**: AudioManager integration via MethodChannel

## Data Models

### Enhanced MediaState

```dart
class MediaState extends Equatable {
  const MediaState({
    this.currentTrack,
    this.playbackState = PlaybackState.stopped,
    this.volume = 0.5,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.isShuffleEnabled = false,
    this.isRepeatEnabled = false,
    this.playlist = const [],
    this.currentIndex = 0,
    this.lastError,
  });
  
  // Add playlist support for Phase 1
  final List<MediaTrack> playlist;
  final int currentIndex;
  final String? lastError;
  
  // Computed properties
  bool get hasNextTrack => currentIndex < playlist.length - 1;
  bool get hasPreviousTrack => currentIndex > 0;
  MediaTrack? get nextTrack => hasNextTrack ? playlist[currentIndex + 1] : null;
  MediaTrack? get previousTrack => hasPreviousTrack ? playlist[currentIndex - 1] : null;
}
```

### MediaTrack Enhancement

```dart
class MediaTrack extends Equatable {
  const MediaTrack({
    required this.id,
    required this.title,
    required this.artist,
    this.album,
    this.duration,
    this.artworkUrl,
    this.filePath,
    this.assetPath, // New: for bundled assets
    this.metadata = const {}, // New: for additional metadata
  });
  
  final String? assetPath;
  final Map<String, dynamic> metadata;
  
  // Factory for asset-based tracks
  factory MediaTrack.fromAsset({
    required String assetPath,
    String? title,
    String? artist,
    String? album,
    Duration? duration,
  }) {
    final filename = assetPath.split('/').last.split('.').first;
    return MediaTrack(
      id: assetPath,
      title: title ?? filename,
      artist: artist ?? 'Unknown Artist',
      album: album,
      duration: duration,
      assetPath: assetPath,
    );
  }
}
```

## Error Handling

### Loading State Management

**Timeout Strategy**:
```dart
class LoadingTimeoutHandler {
  static const Duration maxLoadingTime = Duration(milliseconds: 500);
  static const Duration watchdogTimeout = Duration(seconds: 3);
  
  Timer? _loadingTimer;
  Timer? _watchdogTimer;
  
  void startLoading() {
    _loadingTimer = Timer(maxLoadingTime, () {
      // Emit fallback state if still loading
      _emitFallbackState();
    });
    
    _watchdogTimer = Timer(watchdogTimeout, () {
      // Show "Not initialized" error
      _emitErrorState('Media system not initialized');
    });
  }
}
```

**Error Recovery**:
```dart
enum MediaError {
  initializationFailed,
  fileNotFound,
  playbackFailed,
  platformError,
}

class MediaErrorHandler {
  static MediaState handleError(MediaError error, MediaState currentState) {
    return currentState.copyWith(
      playbackState: PlaybackState.stopped,
      lastError: error.message,
    );
  }
  
  static Future<void> retryOperation(MediaError error) async {
    switch (error) {
      case MediaError.initializationFailed:
        await _reinitializePlayer();
      case MediaError.fileNotFound:
        await _reloadAssets();
      // ... other recovery strategies
    }
  }
}
```

## Testing Strategy

### Unit Tests

**MediaControlUseCase Tests**:
```dart
group('MediaControlUseCase', () {
  test('playPause toggles between play and pause states', () async {
    // Given: paused state
    when(mockRepository.currentState).thenReturn(pausedState);
    
    // When: playPause called
    await useCase.playPause();
    
    // Then: play method called
    verify(mockRepository.play()).called(1);
  });
  
  test('setVolume clamps values between 0.0 and 1.0', () async {
    // Test volume bounds
    await useCase.setVolume(1.5); // Should clamp to 1.0
    verify(mockRepository.setVolume(1.0)).called(1);
  });
});
```

**State Transition Tests**:
```dart
group('MediaState Transitions', () {
  test('idle to playing transition', () {
    final initialState = MediaState.initial();
    final playingState = initialState.copyWith(
      playbackState: PlaybackState.playing,
      currentTrack: sampleTrack,
    );
    
    expect(playingState.isPlaying, isTrue);
    expect(playingState.currentTrack, equals(sampleTrack));
  });
});
```

### Integration Tests

**App Launch to Playback Test**:
```dart
testWidgets('Complete playback flow', (tester) async {
  // Launch app
  await tester.pumpWidget(MyApp());
  await tester.pumpAndSettle();
  
  // Verify initial idle state
  expect(find.text('No track selected'), findsOneWidget);
  
  // Select and play track
  await tester.tap(find.text('Janiye.mp3'));
  await tester.pumpAndSettle();
  
  await tester.tap(find.byIcon(Icons.play_arrow));
  await tester.pump(Duration(seconds: 2));
  
  // Verify playing state with position > 0
  final mediaState = tester.widget<Consumer>(
    find.byType(Consumer)
  ).builder(context, ref, child);
  
  expect(mediaState.isPlaying, isTrue);
  expect(mediaState.position.inMilliseconds, greaterThan(0));
});
```

### Manual Testing Checklist

**Platform Testing**:
- [ ] macOS: `flutter run -d macos` launches successfully
- [ ] Android: `flutter run -d android` works on emulator
- [ ] Windows: `flutter run -d windows` compiles and runs

**Functionality Testing**:
- [ ] App launches to idle state within 500ms
- [ ] Sample tracks load and display metadata
- [ ] Play/pause controls work immediately
- [ ] Volume slider updates in real-time
- [ ] Next/previous navigation works
- [ ] No infinite loading spinners appear
- [ ] Error states show retry options

## Implementation Notes

### just_audio Integration

**Player Initialization**:
```dart
class LocalMediaDataSource {
  late final AudioPlayer _player;
  
  LocalMediaDataSource() {
    _player = AudioPlayer();
    _setupPlayerListeners();
    _emitInitialState(); // Critical: immediate state emission
  }
  
  void _setupPlayerListeners() {
    _player.positionStream.listen(_onPositionChanged);
    _player.playbackEventStream.listen(_onPlaybackEvent);
    _player.playerStateStream.listen(_onPlayerStateChanged);
  }
}
```

**Asset Loading Strategy**:
```dart
Future<void> _loadSampleTracks() async {
  final tracks = [
    MediaTrack.fromAsset(assetPath: 'assets/sample_music/Janiye.mp3'),
    MediaTrack.fromAsset(assetPath: 'assets/sample_music/Naina.mp3'),
    MediaTrack.fromAsset(assetPath: 'assets/sample_music/SIRRA.mp3'),
    MediaTrack.fromAsset(assetPath: 'assets/sample_music/track2.mp3'),
    MediaTrack.fromAsset(assetPath: 'assets/sample_music/track3.mp3'),
  ];
  
  // Load metadata for each track
  for (final track in tracks) {
    await _loadTrackMetadata(track);
  }
  
  _sampleTracks.addAll(tracks);
}
```

### Performance Considerations

**Memory Management**:
- Dispose AudioPlayer properly in LocalMediaDataSource
- Use StreamController.broadcast for multiple listeners
- Implement proper cleanup in Riverpod providers

**UI Responsiveness**:
- Use StreamBuilder for real-time position updates
- Implement debouncing for volume slider
- Cache artwork and metadata to avoid repeated loading

**Platform Optimization**:
- macOS: Use AVAudioSession for proper audio routing
- Android: Implement MediaSession for lock screen controls
- Windows: Handle audio focus and system volume integration

This design ensures immediate user feedback, eliminates infinite loading states, and provides a solid foundation for Phase 2 remote synchronization features.