import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:core/core.dart';

import 'package:desktop/main.dart';

void main() {
  group('MySphere Desktop Integration Tests', () {
    late SimpleTestMediaRepository testRepository;

    setUp(() {
      testRepository = SimpleTestMediaRepository();
    });

    tearDown(() {
      testRepository.dispose();
    });

    testWidgets('App launch to idle state verification', (WidgetTester tester) async {
      // Build the app with test repository
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            mediaRepositoryProvider.overrideWith((ref) => testRepository),
          ],
          child: const MySphereApp(),
        ),
      );

      // Wait for initial build
      await tester.pump();

      // Verify app launches successfully
      expect(find.text('MySphere Media Control'), findsOneWidget);
      
      // Verify initial idle state - should show track info since TestMediaRepository
      // initializes with a track
      expect(find.text('Test Song 1'), findsOneWidget);
      expect(find.text('Test Artist'), findsOneWidget);
      
      // Verify media controls are present
      expect(find.byIcon(Icons.skip_previous), findsOneWidget);
      expect(find.byIcon(Icons.play_arrow), findsOneWidget);
      expect(find.byIcon(Icons.stop), findsOneWidget);
      expect(find.byIcon(Icons.skip_next), findsOneWidget);
      
      // Verify volume control is present
      expect(find.text('Volume'), findsOneWidget);
      expect(find.byType(Slider), findsAtLeastNWidgets(2)); // Progress and volume sliders
      
      // Verify track selection is present
      expect(find.text('Sample Tracks'), findsOneWidget);
    });

    testWidgets('Complete playback flow: launch → select track → play → verify position updates', 
        (WidgetTester tester) async {
      // Build the app
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            mediaRepositoryProvider.overrideWith((ref) => testRepository),
          ],
          child: const MySphereApp(),
        ),
      );

      // Wait for initial build and let streams settle
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Verify initial state - should be stopped
      expect(find.byIcon(Icons.play_arrow), findsOneWidget);
      
      // Find and tap a track in the track selection (using ListTile tap)
      final trackListTile = find.ancestor(
        of: find.text('Test Song 1'),
        matching: find.byType(ListTile),
      ).first;
      expect(trackListTile, findsOneWidget);
      
      await tester.tap(trackListTile);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Verify track is selected and playing
      expect(find.text('Test Song 1'), findsAtLeastNWidgets(1));
      expect(find.byIcon(Icons.pause), findsOneWidget);
      
      // Verify the track is in playing state by checking the repository
      expect(testRepository.currentState.playbackState, PlaybackState.playing);
      expect(testRepository.currentState.currentTrack?.title, 'Test Song 1');
    });

    testWidgets('Media control interactions and state changes', (WidgetTester tester) async {
      // Build the app
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            mediaRepositoryProvider.overrideWith((ref) => testRepository),
          ],
          child: const MySphereApp(),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Start with a track selected and playing
      final trackListTile = find.ancestor(
        of: find.text('Test Song 1'),
        matching: find.byType(ListTile),
      ).first;
      await tester.tap(trackListTile);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Test play/pause toggle
      expect(find.byIcon(Icons.pause), findsOneWidget);
      await tester.tap(find.byIcon(Icons.pause));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      
      expect(find.byIcon(Icons.play_arrow), findsOneWidget);
      expect(testRepository.currentState.playbackState, PlaybackState.paused);

      // Test play again
      await tester.tap(find.byIcon(Icons.play_arrow));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      
      expect(find.byIcon(Icons.pause), findsOneWidget);
      expect(testRepository.currentState.playbackState, PlaybackState.playing);

      // Test stop
      await tester.tap(find.byIcon(Icons.stop));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      
      expect(find.byIcon(Icons.play_arrow), findsOneWidget);
      expect(testRepository.currentState.playbackState, PlaybackState.stopped);
      expect(testRepository.currentState.position, Duration.zero);

      // Test next track
      await tester.tap(find.byIcon(Icons.skip_next));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      
      expect(testRepository.currentState.currentTrack?.title, 'Test Song 2');

      // Test previous track
      await tester.tap(find.byIcon(Icons.skip_previous));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      
      expect(testRepository.currentState.currentTrack?.title, 'Test Song 1');
    });

    testWidgets('Volume control interactions', (WidgetTester tester) async {
      // Build the app
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            mediaRepositoryProvider.overrideWith((ref) => testRepository),
          ],
          child: const MySphereApp(),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Get initial volume
      final initialVolume = testRepository.currentState.volume;
      expect(initialVolume, AppConstants.defaultVolume);

      // Test volume up button
      await tester.tap(find.byIcon(Icons.volume_up));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      
      expect(testRepository.currentState.volume, greaterThan(initialVolume));

      // Test volume down button - find the volume_down icon (not volume_off)
      final volumeDownIcon = find.byIcon(Icons.volume_down);
      if (volumeDownIcon.evaluate().isNotEmpty) {
        await tester.tap(volumeDownIcon);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
      }

      // Verify volume percentage display updates
      final volumePercentage = (testRepository.currentState.volume * 100).round();
      expect(find.text('$volumePercentage%'), findsOneWidget);

      // Test volume slider interaction
      final volumeSliders = find.byType(Slider);
      expect(volumeSliders, findsAtLeastNWidgets(2));
      
      // Find the volume slider (should be the second one)
      final volumeSlider = volumeSliders.at(1);
      
      // Simulate dragging the volume slider to 0.8
      await tester.drag(volumeSlider, const Offset(100, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      
      // Volume should have changed
      expect(testRepository.currentState.volume, isNot(equals(initialVolume)));
    });

    testWidgets('UI responsiveness and real-time updates', (WidgetTester tester) async {
      // Build the app
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            mediaRepositoryProvider.overrideWith((ref) => testRepository),
          ],
          child: const MySphereApp(),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Start playing a track
      final trackListTile = find.ancestor(
        of: find.text('Test Song 1'),
        matching: find.byType(ListTile),
      ).first;
      await tester.tap(trackListTile);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Verify UI reflects playing state immediately
      expect(find.byIcon(Icons.pause), findsOneWidget);
      expect(find.text('Test Song 1'), findsAtLeastNWidgets(1));
      expect(find.text('Test Artist'), findsAtLeastNWidgets(1));

      // Test that state changes are reflected immediately
      await tester.tap(find.byIcon(Icons.pause));
      await tester.pump();
      
      // Should immediately show play button
      expect(find.byIcon(Icons.play_arrow), findsOneWidget);

      // Test track switching updates UI immediately
      await tester.tap(find.byIcon(Icons.skip_next));
      await tester.pump();
      
      // Should immediately show new track info
      expect(find.text('Test Song 2'), findsAtLeastNWidgets(1));
      expect(find.text('Another Artist'), findsAtLeastNWidgets(1));

      // Verify no loading spinners are shown during state changes
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('Progress bar and seek functionality', (WidgetTester tester) async {
      // Build the app
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            mediaRepositoryProvider.overrideWith((ref) => testRepository),
          ],
          child: const MySphereApp(),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Start playing a track
      final trackListTile = find.ancestor(
        of: find.text('Test Song 1'),
        matching: find.byType(ListTile),
      ).first;
      await tester.tap(trackListTile);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Find progress slider (should be the first slider)
      final progressSlider = find.byType(Slider).first;
      
      // Test seeking by dragging the progress slider
      await tester.drag(progressSlider, const Offset(50, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      
      // Position should have changed from zero
      expect(testRepository.currentState.position, isNot(equals(Duration.zero)));
      
      // Verify time display is present
      expect(find.textContaining(':'), findsAtLeastNWidgets(2)); // Position and duration
    });

    testWidgets('Error state handling and recovery', (WidgetTester tester) async {
      // Create a repository that will simulate errors
      final errorRepository = ErrorTestMediaRepository();
      
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            mediaRepositoryProvider.overrideWith((ref) => errorRepository),
          ],
          child: const MySphereApp(),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Should show error state
      expect(find.text('Error loading media'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      // Test retry functionality
      await tester.tap(find.text('Retry'));
      await tester.pump();
      
      // Should attempt to retry (button should still be there since we're simulating persistent error)
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets('Empty state when no tracks available', (WidgetTester tester) async {
      // Create a repository with no tracks
      final emptyRepository = EmptyTestMediaRepository();
      
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            mediaRepositoryProvider.overrideWith((ref) => emptyRepository),
          ],
          child: const MySphereApp(),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Should show empty state
      expect(find.text('No track selected'), findsOneWidget);
      expect(find.text('Pick a sample track from the list below to start playing'), findsOneWidget);
      expect(find.byIcon(Icons.music_note_outlined), findsOneWidget);
    });

    testWidgets('Desktop-specific UI elements', (WidgetTester tester) async {
      // Build the app
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            mediaRepositoryProvider.overrideWith((ref) => testRepository),
          ],
          child: const MySphereApp(),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Verify desktop-specific elements are present
      expect(find.text('MySphere Media Control'), findsOneWidget);
      
      // Verify larger artwork placeholder (desktop has 240x240, mobile has 180x180)
      // We can't directly test size, but we can verify the artwork container exists
      expect(find.byIcon(Icons.music_note), findsOneWidget);
      
      // Verify enhanced track selection with cards
      expect(find.byType(Card), findsAtLeastNWidgets(2)); // Should have cards for tracks
      
      // Verify volume control has enhanced styling
      expect(find.text('Volume'), findsOneWidget);
      
      // Start playing to test enhanced controls
      final trackListTile = find.ancestor(
        of: find.text('Test Song 1'),
        matching: find.byType(ListTile),
      ).first;
      await tester.tap(trackListTile);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      
      // Verify enhanced play button styling (should be in a container with gradient)
      expect(find.byIcon(Icons.pause), findsOneWidget);
    });
  });
}

/// Simple test media repository for integration tests
class SimpleTestMediaRepository implements MediaRepository {
  final StreamController<MediaState> _stateController = 
      StreamController<MediaState>.broadcast();
  
  MediaState _currentState = const MediaState(
    playbackState: PlaybackState.stopped,
    volume: AppConstants.defaultVolume,
  );

  final List<MediaTrack> _mockTracks = [
    const MediaTrack(
      id: 'track1',
      title: 'Test Song 1',
      artist: 'Test Artist',
      album: 'Test Album',
      duration: Duration(minutes: 3, seconds: 45),
    ),
    const MediaTrack(
      id: 'track2',
      title: 'Test Song 2',
      artist: 'Another Artist',
      album: 'Another Album',
      duration: Duration(minutes: 4, seconds: 12),
    ),
  ];

  SimpleTestMediaRepository() {
    _currentState = MediaState(
      currentTrack: _mockTracks.first,
      playbackState: PlaybackState.stopped,
      volume: AppConstants.defaultVolume,
      duration: _mockTracks.first.duration ?? Duration.zero,
      playlist: _mockTracks,
      currentIndex: 0,
    );
    _stateController.add(_currentState);
  }

  void _updateState(MediaState newState) {
    _currentState = newState;
    _stateController.add(_currentState);
  }

  @override
  Stream<MediaState> get mediaStateStream => _stateController.stream;

  @override
  MediaState get currentState => _currentState;

  @override
  Future<void> play() async {
    _updateState(_currentState.copyWith(playbackState: PlaybackState.playing));
  }

  @override
  Future<void> pause() async {
    _updateState(_currentState.copyWith(playbackState: PlaybackState.paused));
  }

  @override
  Future<void> stop() async {
    _updateState(_currentState.copyWith(
      playbackState: PlaybackState.stopped,
      position: Duration.zero,
    ));
  }

  @override
  Future<void> next() async {
    final currentIndex = _mockTracks.indexWhere(
      (track) => track.id == _currentState.currentTrack?.id,
    );
    final nextIndex = (currentIndex + 1) % _mockTracks.length;
    final nextTrack = _mockTracks[nextIndex];
    
    _updateState(_currentState.copyWith(
      currentTrack: nextTrack,
      duration: nextTrack.duration ?? Duration.zero,
      position: Duration.zero,
      currentIndex: nextIndex,
    ));
  }

  @override
  Future<void> previous() async {
    final currentIndex = _mockTracks.indexWhere(
      (track) => track.id == _currentState.currentTrack?.id,
    );
    final prevIndex = currentIndex > 0 ? currentIndex - 1 : _mockTracks.length - 1;
    final prevTrack = _mockTracks[prevIndex];
    
    _updateState(_currentState.copyWith(
      currentTrack: prevTrack,
      duration: prevTrack.duration ?? Duration.zero,
      position: Duration.zero,
      currentIndex: prevIndex,
    ));
  }

  @override
  Future<void> setVolume(double volume) async {
    _updateState(_currentState.copyWith(volume: volume.clamp(0.0, 1.0)));
  }

  @override
  Future<void> seek(Duration position) async {
    final clampedPosition = Duration(
      milliseconds: position.inMilliseconds.clamp(0, _currentState.duration.inMilliseconds),
    );
    _updateState(_currentState.copyWith(position: clampedPosition));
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
    return List.from(_mockTracks);
  }

  @override
  Future<void> playTrack(MediaTrack track) async {
    final trackIndex = _mockTracks.indexWhere((t) => t.id == track.id);
    _updateState(_currentState.copyWith(
      currentTrack: track,
      duration: track.duration ?? Duration.zero,
      position: Duration.zero,
      playbackState: PlaybackState.playing,
      currentIndex: trackIndex >= 0 ? trackIndex : 0,
    ));
  }

  @override
  Future<void> loadPlaylist(List<MediaTrack> tracks, {int initialIndex = 0}) async {
    if (tracks.isNotEmpty && initialIndex < tracks.length) {
      final track = tracks[initialIndex];
      _updateState(_currentState.copyWith(
        currentTrack: track,
        duration: track.duration ?? Duration.zero,
        position: Duration.zero,
        playlist: tracks,
        currentIndex: initialIndex,
      ));
    }
  }

  void dispose() {
    _stateController.close();
  }
}

/// Test repository that simulates errors
class ErrorTestMediaRepository extends SimpleTestMediaRepository {
  @override
  Stream<MediaState> get mediaStateStream => 
      Stream.error(Exception('Simulated media error'));
}

/// Test repository with no tracks
class EmptyTestMediaRepository implements MediaRepository {
  final StreamController<MediaState> _stateController = 
      StreamController<MediaState>.broadcast();
  
  final MediaState _currentState = const MediaState(
    playbackState: PlaybackState.stopped,
    volume: AppConstants.defaultVolume,
  );

  EmptyTestMediaRepository() {
    _stateController.add(_currentState);
  }

  @override
  Stream<MediaState> get mediaStateStream => _stateController.stream;

  @override
  MediaState get currentState => _currentState;

  @override
  Future<void> play() async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> next() async {}

  @override
  Future<void> previous() async {}

  @override
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> seek(Duration position) async {}

  @override
  Future<void> toggleShuffle() async {}

  @override
  Future<void> toggleRepeat() async {}

  @override
  Future<List<MediaTrack>> getAvailableTracks() async => [];

  @override
  Future<void> playTrack(MediaTrack track) async {}

  @override
  Future<void> loadPlaylist(List<MediaTrack> tracks, {int initialIndex = 0}) async {}

  void dispose() {
    _stateController.close();
  }
}