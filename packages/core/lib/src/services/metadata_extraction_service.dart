import 'dart:async';
import 'package:just_audio/just_audio.dart';
import '../models/media_track.dart';
import '../utils/logger.dart';

/// Service for extracting metadata from audio files
/// Supports both asset-based and file-based audio sources
class MetadataExtractionService {
  static final MetadataExtractionService _instance = MetadataExtractionService._internal();
  factory MetadataExtractionService() => _instance;
  MetadataExtractionService._internal();

  /// Extract metadata from an audio source using just_audio
  /// Returns a MediaTrack with extracted metadata or fallback values
  Future<MediaTrack> extractMetadata({
    required String id,
    String? assetPath,
    String? filePath,
  }) async {
    try {
      // Create a temporary AudioPlayer for metadata extraction
      final player = AudioPlayer();
      
      try {
        // Set up the audio source
        AudioSource audioSource;
        if (assetPath != null) {
          audioSource = AudioSource.asset(assetPath);
        } else if (filePath != null) {
          audioSource = AudioSource.file(filePath);
        } else {
          throw ArgumentError('Either assetPath or filePath must be provided');
        }

        // Load the audio source to extract metadata
        await player.setAudioSource(audioSource);
        
        // Wait for duration to be available (indicates metadata is loaded)
        Duration? duration;
        final completer = Completer<void>();
        late StreamSubscription subscription;
        
        subscription = player.durationStream.listen((d) {
          if (d != null) {
            duration = d;
            subscription.cancel();
            completer.complete();
          }
        });
        
        // Wait for duration with timeout
        await completer.future.timeout(
          const Duration(seconds: 5),
          onTimeout: () {
            subscription.cancel();
            AppLogger.warning('Timeout waiting for duration for: $id');
          },
        );

        // Extract metadata from the player's sequence
        String? title;
        String? artist;
        String? album;
        
        final sequence = player.sequence;
        if (sequence != null && sequence.isNotEmpty) {
          final audioSource = sequence.first.tag;
          if (audioSource is Map) {
            title = audioSource['title'] as String?;
            artist = audioSource['artist'] as String?;
            album = audioSource['album'] as String?;
          }
        }

        // Create MediaTrack with extracted or fallback metadata
        return _createTrackWithMetadata(
          id: id,
          assetPath: assetPath,
          filePath: filePath,
          extractedTitle: title,
          extractedArtist: artist,
          extractedAlbum: album,
          duration: duration,
        );
        
      } finally {
        // Always dispose the temporary player
        await player.dispose();
      }
      
    } catch (e, stackTrace) {
      AppLogger.error('Failed to extract metadata for: $id', e, stackTrace);
      
      // Return track with fallback metadata on error
      return _createTrackWithMetadata(
        id: id,
        assetPath: assetPath,
        filePath: filePath,
        extractedTitle: null,
        extractedArtist: null,
        extractedAlbum: null,
        duration: null,
      );
    }
  }

  /// Extract metadata from multiple audio sources in batch
  Future<List<MediaTrack>> extractMetadataBatch(List<Map<String, String?>> sources) async {
    final tracks = <MediaTrack>[];
    
    for (final source in sources) {
      final id = source['id']!;
      final assetPath = source['assetPath'];
      final filePath = source['filePath'];
      
      try {
        final track = await extractMetadata(
          id: id,
          assetPath: assetPath,
          filePath: filePath,
        );
        tracks.add(track);
      } catch (e) {
        AppLogger.error('Failed to extract metadata for batch item: $id', e);
        // Continue with other tracks even if one fails
      }
    }
    
    return tracks;
  }

  /// Create MediaTrack with extracted metadata and fallback logic
  MediaTrack _createTrackWithMetadata({
    required String id,
    String? assetPath,
    String? filePath,
    String? extractedTitle,
    String? extractedArtist,
    String? extractedAlbum,
    Duration? duration,
  }) {
    // Determine the source filename for fallback
    String filename;
    if (assetPath != null) {
      filename = assetPath.split('/').last;
    } else if (filePath != null) {
      filename = filePath.split('/').last;
    } else {
      filename = id;
    }
    
    // Apply fallback logic for title
    final title = extractedTitle ?? _generateTitleFromFilename(filename);
    
    // Apply fallback logic for artist
    final artist = extractedArtist ?? _generateArtistFromFilename(filename);
    
    // Apply fallback logic for album
    final album = extractedAlbum; // No fallback for album, can be null
    
    return MediaTrack(
      id: id,
      title: title,
      artist: artist,
      album: album,
      duration: duration,
      assetPath: assetPath,
      filePath: filePath,
      metadata: {
        'hasExtractedMetadata': extractedTitle != null || extractedArtist != null || extractedAlbum != null,
        'extractionSource': assetPath != null ? 'asset' : 'file',
        'originalFilename': filename,
      },
    );
  }

  /// Generate a clean title from filename with special case handling
  String _generateTitleFromFilename(String filename) {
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
        // Convert underscores and hyphens to spaces, capitalize words
        return nameWithoutExtension
            .replaceAll(RegExp(r'[_-]'), ' ')
            .split(' ')
            .map((word) => word.isNotEmpty 
                ? '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}'
                : word)
            .join(' ');
    }
  }

  /// Generate artist name from filename or use default
  String _generateArtistFromFilename(String filename) {
    final nameWithoutExtension = filename.split('.').first.toLowerCase();
    
    // Handle special cases where we know the artist
    switch (nameWithoutExtension) {
      case 'janiye':
        return 'Vishal Mishra, Rashmeet Kaur';
      case 'naina':
        return 'Diljit Dosanjh, Badshah';
      case 'sirra':
        return 'Guru Randhawa';
      default:
        return 'Unknown Artist';
    }
  }

  /// Validate if a track has sufficient metadata
  bool hasValidMetadata(MediaTrack track) {
    return track.title.isNotEmpty && 
           track.artist.isNotEmpty && 
           track.artist != 'Unknown Artist';
  }

  /// Get metadata quality score (0.0 to 1.0)
  double getMetadataQuality(MediaTrack track) {
    double score = 0.0;
    
    // Title quality
    if (track.title.isNotEmpty && track.title != track.id) {
      score += 0.3;
    }
    
    // Artist quality
    if (track.artist.isNotEmpty && track.artist != 'Unknown Artist') {
      score += 0.3;
    }
    
    // Album quality
    if (track.album != null && track.album!.isNotEmpty) {
      score += 0.2;
    }
    
    // Duration quality
    if (track.duration != null && track.duration! > Duration.zero) {
      score += 0.2;
    }
    
    return score.clamp(0.0, 1.0);
  }
}