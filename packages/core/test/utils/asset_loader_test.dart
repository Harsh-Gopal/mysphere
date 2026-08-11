import 'package:flutter_test/flutter_test.dart';
import 'package:core/core.dart';

void main() {
  group('AssetLoader', () {
    test('should have correct sample audio files list', () {
      expect(AssetLoader.sampleAudioFiles, [
        'Janiye.mp3',
        'Naina.mp3',
        'SIRRA.mp3',
        'track2.mp3',
        'track3.mp3',
      ]);
    });

    test('should generate correct asset paths', () {
      expect(AssetLoader.getAssetPath('Janiye.mp3'), 'assets/sample_music/Janiye.mp3');
      expect(AssetLoader.getAssetPath('track2.mp3'), 'assets/sample_music/track2.mp3');
    });

    test('should extract clean titles from filenames', () {
      // Using reflection to test the private method through the public API
      final track1 = MediaTrack.fromAsset(assetPath: 'assets/sample_music/Janiye.mp3');
      final track2 = MediaTrack.fromAsset(assetPath: 'assets/sample_music/track2.mp3');
      
      expect(track1.title, 'Janiye');
      expect(track2.title, 'track2');
      expect(track1.artist, 'Unknown Artist');
      expect(track1.assetPath, 'assets/sample_music/Janiye.mp3');
    });

    test('should create MediaTrack with correct properties', () {
      final track = MediaTrack.fromAsset(
        assetPath: 'assets/sample_music/Naina.mp3',
        title: 'Custom Title',
        artist: 'Custom Artist',
        album: 'Custom Album',
        duration: const Duration(minutes: 3, seconds: 30),
      );

      expect(track.id, 'assets/sample_music/Naina.mp3');
      expect(track.title, 'Custom Title');
      expect(track.artist, 'Custom Artist');
      expect(track.album, 'Custom Album');
      expect(track.duration, const Duration(minutes: 3, seconds: 30));
      expect(track.assetPath, 'assets/sample_music/Naina.mp3');
    });
  });
}