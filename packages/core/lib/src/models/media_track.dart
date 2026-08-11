import 'package:equatable/equatable.dart';

class MediaTrack extends Equatable {
  const MediaTrack({
    required this.id,
    required this.title,
    required this.artist,
    this.album,
    this.duration,
    this.artworkUrl,
    this.filePath,
    this.assetPath,
    this.metadata = const {},
  });

  final String id;
  final String title;
  final String artist;
  final String? album;
  final Duration? duration;
  final String? artworkUrl;
  final String? filePath;
  final String? assetPath;
  final Map<String, dynamic> metadata;

  MediaTrack copyWith({
    String? id,
    String? title,
    String? artist,
    String? album,
    Duration? duration,
    String? artworkUrl,
    String? filePath,
    String? assetPath,
    Map<String, dynamic>? metadata,
  }) {
    return MediaTrack(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      duration: duration ?? this.duration,
      artworkUrl: artworkUrl ?? this.artworkUrl,
      filePath: filePath ?? this.filePath,
      assetPath: assetPath ?? this.assetPath,
      metadata: metadata ?? this.metadata,
    );
  }

  @override
  List<Object?> get props => [id, title, artist, album, duration, artworkUrl, filePath, assetPath, metadata];

  // Factory for asset-based tracks (simple version without metadata extraction)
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

  // Factory for file-based tracks (simple version without metadata extraction)
  factory MediaTrack.fromFile({
    required String filePath,
    String? title,
    String? artist,
    String? album,
    Duration? duration,
  }) {
    final filename = filePath.split('/').last.split('.').first;
    return MediaTrack(
      id: filePath,
      title: title ?? filename,
      artist: artist ?? 'Unknown Artist',
      album: album,
      duration: duration,
      filePath: filePath,
    );
  }

  // Factory for creating a track with full metadata
  factory MediaTrack.withMetadata({
    required String id,
    required String title,
    required String artist,
    String? album,
    Duration? duration,
    String? artworkUrl,
    String? filePath,
    String? assetPath,
    Map<String, dynamic> metadata = const {},
  }) {
    return MediaTrack(
      id: id,
      title: title,
      artist: artist,
      album: album,
      duration: duration,
      artworkUrl: artworkUrl,
      filePath: filePath,
      assetPath: assetPath,
      metadata: metadata,
    );
  }

  // Check if this track has extracted metadata
  bool get hasExtractedMetadata {
    return metadata['hasExtractedMetadata'] == true;
  }

  // Get the original filename if available
  String? get originalFilename {
    return metadata['originalFilename'] as String?;
  }

  // Get the extraction source (asset or file)
  String? get extractionSource {
    return metadata['extractionSource'] as String?;
  }
}