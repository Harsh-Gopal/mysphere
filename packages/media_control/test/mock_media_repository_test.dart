import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:core/core.dart' as core;
import 'package:media_control/media_control.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('MockMediaRepository', () {
    late MockMediaRepository repository;

    setUp(() {
      repository = MockMediaRepository();
    });

    tearDown(() {
      repository.dispose();
    });

    test('initializes with stopped state and first track', () {
      final state = repository.currentState;
      
      expect(state.playbackState, core.PlaybackState.idle);
      expect(state.currentTrack, isNotNull);
      expect(state.currentTrack!.title, 'Janiye');
      expect(state.volume, 0.5);
      expect(state.position, Duration.zero);
    });

    test('play changes state to playing', () async {
      await repository.play();
      
      expect(repository.currentState.playbackState, core.PlaybackState.playing);
    });

    test('pause changes state to paused', () async {
      await repository.play();
      await repository.pause();
      
      expect(repository.currentState.playbackState, core.PlaybackState.paused);
    });

    test('stop changes state to stopped and resets position', () async {
      await repository.play();
      await repository.stop();
      
      expect(repository.currentState.playbackState, core.PlaybackState.stopped);
      expect(repository.currentState.position, Duration.zero);
    });

    test('next advances to next track', () async {
      final initialTrack = repository.currentState.currentTrack!;
      
      await repository.next();
      
      final newTrack = repository.currentState.currentTrack!;
      expect(newTrack.id, isNot(initialTrack.id));
      expect(repository.currentState.position, Duration.zero);
    });

    test('previous goes to previous track', () async {
      await repository.next(); // Go to second track
      final secondTrack = repository.currentState.currentTrack!;
      
      await repository.previous(); // Go back to first track
      
      final firstTrack = repository.currentState.currentTrack!;
      expect(firstTrack.id, isNot(secondTrack.id));
      expect(repository.currentState.position, Duration.zero);
    });

    test('setVolume updates volume', () async {
      await repository.setVolume(0.8);
      
      expect(repository.currentState.volume, 0.8);
    });

    test('setVolume clamps volume between 0 and 1', () async {
      await repository.setVolume(-0.5);
      expect(repository.currentState.volume, 0.0);
      
      await repository.setVolume(1.5);
      expect(repository.currentState.volume, 1.0);
    });

    test('seek updates position', () async {
      const newPosition = Duration(seconds: 30);
      
      await repository.seekTo(newPosition);
      
      expect(repository.currentState.position, newPosition);
    });

    test('seek clamps position to track duration', () async {
      final duration = repository.currentState.duration;
      final beyondDuration = Duration(milliseconds: duration.inMilliseconds + 1000);
      
      await repository.seekTo(beyondDuration);
      
      expect(repository.currentState.position.inMilliseconds, 
             lessThanOrEqualTo(duration.inMilliseconds));
    });

    test('toggleShuffle changes shuffle state', () async {
      final initialShuffle = repository.currentState.isShuffleEnabled;
      
      await repository.toggleShuffle();
      
      expect(repository.currentState.isShuffleEnabled, !initialShuffle);
    });

    test('toggleRepeat changes repeat state', () async {
      final initialRepeat = repository.currentState.isRepeatEnabled;
      
      await repository.toggleRepeat();
      
      expect(repository.currentState.isRepeatEnabled, !initialRepeat);
    });

    test('getAvailableTracks returns mock tracks', () async {
      final tracks = await repository.getAvailableTracks();
      
      expect(tracks, isNotEmpty);
      expect(tracks.length, 3);
      expect(tracks.first.title, 'Janiye');
    });

    test('playTrack changes current track and starts playing', () async {
      final tracks = await repository.getAvailableTracks();
      final targetTrack = tracks[1]; // Second track
      
      await repository.playTrack(targetTrack);
      
      expect(repository.currentState.currentTrack!.id, targetTrack.id);
      expect(repository.currentState.playbackState, core.PlaybackState.playing);
      expect(repository.currentState.position, Duration.zero);
    });

    test('mediaStateStream emits state changes', () async {
      final states = <core.MediaState>[];
      final subscription = repository.mediaStateStream.listen(states.add);
      
      await repository.play();
      await repository.pause();
      
      await Future.delayed(const Duration(milliseconds: 100));
      subscription.cancel();
      
      expect(states.length, greaterThanOrEqualTo(2));
      expect(states.any((s) => s.playbackState == core.PlaybackState.playing), true);
      expect(states.any((s) => s.playbackState == core.PlaybackState.paused), true);
    });
  });
}