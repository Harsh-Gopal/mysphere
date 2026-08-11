import 'package:flutter_test/flutter_test.dart';
import 'package:core/core.dart';

void main() {
  group('MetadataExtractionService', () {
    late MetadataExtractionService service;

    setUp(() {
      service = MetadataExtractionService();
    });

    group('_generateTitleFromFilename', () {
      test('should handle special case filenames', () {
        // Using reflection to access private method for testing
        // In a real scenario, we'd make this method public or test through public interface
        
        // Test through the public interface by creating tracks
        final track1 = MediaTrack.fromAsset(assetPath: 'assets/sample_music/Janiye.mp3');
        final track2 = MediaTrack.fromAsset(assetPath: 'assets/sample_music/SIRRA.mp3');
        final track3 = MediaTrack.fromAsset(assetPath: 'assets/sample_music/track2.mp3');
        
        // These will use the fallback logic in the fromAsset factory
        expect(track1.title, equals('Janiye'));
        expect(track2.title, equals('SIRRA'));
        expect(track3.title, equals('track2'));
      });
    });

    group('getMetadataQuality', () {
      test('should return 0.0 for minimal metadata', () {
        final track = MediaTrack(
          id: 'test',
          title: '',
          artist: '',
        );
        
        final quality = service.getMetadataQuality(track);
        expect(quality, equals(0.0));
      });

      test('should return higher score for complete metadata', () {
        final track = MediaTrack(
          id: 'test',
          title: 'Test Song',
          artist: 'Test Artist',
          album: 'Test Album',
          duration: const Duration(minutes: 3),
        );
        
        final quality = service.getMetadataQuality(track);
        expect(quality, equals(1.0));
      });

      test('should return partial score for incomplete metadata', () {
        final track = MediaTrack(
          id: 'test',
          title: 'Test Song',
          artist: 'Test Artist',
        );
        
        final quality = service.getMetadataQuality(track);
        expect(quality, equals(0.6)); // 0.3 for title + 0.3 for artist
      });
    });

    group('hasValidMetadata', () {
      test('should return false for empty or unknown artist', () {
        final track1 = MediaTrack(
          id: 'test',
          title: 'Test Song',
          artist: '',
        );
        
        final track2 = MediaTrack(
          id: 'test',
          title: 'Test Song',
          artist: 'Unknown Artist',
        );
        
        expect(service.hasValidMetadata(track1), isFalse);
        expect(service.hasValidMetadata(track2), isFalse);
      });

      test('should return true for valid metadata', () {
        final track = MediaTrack(
          id: 'test',
          title: 'Test Song',
          artist: 'Test Artist',
        );
        
        expect(service.hasValidMetadata(track), isTrue);
      });
    });

    group('MediaTrack factory methods', () {
      test('fromAsset should create track with asset path', () {
        final track = MediaTrack.fromAsset(
          assetPath: 'assets/sample_music/test.mp3',
          title: 'Test Title',
          artist: 'Test Artist',
        );
        
        expect(track.assetPath, equals('assets/sample_music/test.mp3'));
        expect(track.title, equals('Test Title'));
        expect(track.artist, equals('Test Artist'));
        expect(track.id, equals('assets/sample_music/test.mp3'));
      });

      test('fromFile should create track with file path', () {
        final track = MediaTrack.fromFile(
          filePath: '/path/to/test.mp3',
          title: 'Test Title',
          artist: 'Test Artist',
        );
        
        expect(track.filePath, equals('/path/to/test.mp3'));
        expect(track.title, equals('Test Title'));
        expect(track.artist, equals('Test Artist'));
        expect(track.id, equals('/path/to/test.mp3'));
      });

      test('withMetadata should create track with full metadata', () {
        final track = MediaTrack.withMetadata(
          id: 'test-id',
          title: 'Test Title',
          artist: 'Test Artist',
          album: 'Test Album',
          duration: const Duration(minutes: 3),
          metadata: {'hasExtractedMetadata': true},
        );
        
        expect(track.id, equals('test-id'));
        expect(track.title, equals('Test Title'));
        expect(track.artist, equals('Test Artist'));
        expect(track.album, equals('Test Album'));
        expect(track.duration, equals(const Duration(minutes: 3)));
        expect(track.hasExtractedMetadata, isTrue);
      });
    });

    group('MediaTrack metadata properties', () {
      test('hasExtractedMetadata should return correct value', () {
        final track1 = MediaTrack(
          id: 'test',
          title: 'Test',
          artist: 'Test',
          metadata: {'hasExtractedMetadata': true},
        );
        
        final track2 = MediaTrack(
          id: 'test',
          title: 'Test',
          artist: 'Test',
        );
        
        expect(track1.hasExtractedMetadata, isTrue);
        expect(track2.hasExtractedMetadata, isFalse);
      });

      test('originalFilename should return correct value', () {
        final track = MediaTrack(
          id: 'test',
          title: 'Test',
          artist: 'Test',
          metadata: {'originalFilename': 'test.mp3'},
        );
        
        expect(track.originalFilename, equals('test.mp3'));
      });

      test('extractionSource should return correct value', () {
        final track = MediaTrack(
          id: 'test',
          title: 'Test',
          artist: 'Test',
          metadata: {'extractionSource': 'asset'},
        );
        
        expect(track.extractionSource, equals('asset'));
      });
    });
  });
}