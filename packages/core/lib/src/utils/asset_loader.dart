import 'dart:async';
import 'package:flutter/services.dart';
import '../models/media_track.dart';
import '../services/metadata_extraction_service.dart';

/// Utility class for loading bundled audio assets
class AssetLoader {
  static const String _assetBasePath = 'assets/sample_music';
  
  /// List of available sample audio files
  static const List<String> sampleAudioFiles = [
    'Janiye.mp3',
    'Naina.mp3',
    'SIRRA.mp3',
    'track2.mp3',
    'track3.mp3',
  ];
  
  /// Load all sample tracks from assets
  static Future<List<MediaTrack>> loadSampleTracks() async {
    final tracks = <MediaTrack>[];
    
    for (final filename in sampleAudioFiles) {
      final assetPath = '$_assetBasePath/$filename';
      
      // Verify asset exists
      if (await _assetExists(assetPath)) {
        final track = MediaTrack.fromAsset(
          assetPath: assetPath,
          title: _extractTitleFromFilename(filename),
        );
        tracks.add(track);
      }
    }
    
    return tracks;
  }

  /// Load all sample tracks with metadata extraction
  static Future<List<MediaTrack>> loadSampleTracksWithMetadata() async {
    final metadataService = MetadataExtractionService();
    final sources = <Map<String, String?>>[];
    
    // Prepare sources for batch metadata extraction
    for (final filename in sampleAudioFiles) {
      final assetPath = '$_assetBasePath/$filename';
      
      // Verify asset exists
      if (await _assetExists(assetPath)) {
        sources.add({
          'id': assetPath,
          'assetPath': assetPath,
          'filePath': null,
        });
      }
    }
    
    // Extract metadata for all tracks
    return await metadataService.extractMetadataBatch(sources);
  }

  /// Load a single track with metadata extraction
  static Future<MediaTrack?> loadTrackWithMetadata(String filename) async {
    final assetPath = '$_assetBasePath/$filename';
    
    // Verify asset exists
    if (!await _assetExists(assetPath)) {
      return null;
    }
    
    final metadataService = MetadataExtractionService();
    return await metadataService.extractMetadata(
      id: assetPath,
      assetPath: assetPath,
    );
  }
  
  /// Check if an asset exists
  static Future<bool> _assetExists(String assetPath) async {
    try {
      await rootBundle.load(assetPath);
      return true;
    } catch (e) {
      return false;
    }
  }
  
  /// Extract a clean title from filename
  static String _extractTitleFromFilename(String filename) {
    // Remove extension
    final nameWithoutExtension = filename.split('.').first;
    
    // Handle special cases for better titles
    switch (nameWithoutExtension.toLowerCase()) {
      case 'janiye':
        return 'Janiye';
      case 'naina':
        return 'Naina';
      case 'sirra':
        return 'SIRRA';
      case 'track2':
        return 'Sample Track 2';
      case 'track3':
        return 'Sample Track 3';
      default:
        return nameWithoutExtension;
    }
  }
  
  /// Get asset path for a given filename
  static String getAssetPath(String filename) {
    return '$_assetBasePath/$filename';
  }
  
  /// Verify all sample assets are accessible
  static Future<Map<String, bool>> verifyAllAssets() async {
    final results = <String, bool>{};
    
    for (final filename in sampleAudioFiles) {
      final assetPath = '$_assetBasePath/$filename';
      results[filename] = await _assetExists(assetPath);
    }
    
    return results;
  }
}