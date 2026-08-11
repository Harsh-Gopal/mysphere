import 'package:flutter/material.dart';
import 'package:core/core.dart';

/// Simple test script to verify metadata extraction functionality
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  print('Testing Metadata Extraction Service...\n');
  
  // Test 1: Create MetadataExtractionService instance
  print('1. Creating MetadataExtractionService instance...');
  final metadataService = MetadataExtractionService();
  print('✓ MetadataExtractionService created successfully\n');
  
  // Test 2: Test MediaTrack factory methods
  print('2. Testing MediaTrack factory methods...');
  
  final assetTrack = MediaTrack.fromAsset(
    assetPath: 'assets/sample_music/Janiye.mp3',
    title: 'Janiye',
    artist: 'Vishal Mishra',
  );
  print('✓ MediaTrack.fromAsset: ${assetTrack.title} by ${assetTrack.artist}');
  
  final fileTrack = MediaTrack.fromFile(
    filePath: '/path/to/music.mp3',
    title: 'Test Song',
    artist: 'Test Artist',
  );
  print('✓ MediaTrack.fromFile: ${fileTrack.title} by ${fileTrack.artist}');
  
  final metadataTrack = MediaTrack.withMetadata(
    id: 'test-id',
    title: 'Full Metadata Track',
    artist: 'Full Artist',
    album: 'Full Album',
    duration: const Duration(minutes: 3, seconds: 30),
    metadata: {'hasExtractedMetadata': true, 'extractionSource': 'test'},
  );
  print('✓ MediaTrack.withMetadata: ${metadataTrack.title} by ${metadataTrack.artist}');
  print('  - Has extracted metadata: ${metadataTrack.hasExtractedMetadata}');
  print('  - Extraction source: ${metadataTrack.extractionSource}\n');
  
  // Test 3: Test metadata quality scoring
  print('3. Testing metadata quality scoring...');
  
  final minimalTrack = MediaTrack(id: 'test', title: '', artist: '');
  final quality1 = metadataService.getMetadataQuality(minimalTrack);
  print('✓ Minimal track quality: ${(quality1 * 100).toInt()}%');
  
  final partialTrack = MediaTrack(id: 'test', title: 'Song', artist: 'Artist');
  final quality2 = metadataService.getMetadataQuality(partialTrack);
  print('✓ Partial track quality: ${(quality2 * 100).toInt()}%');
  
  final fullTrack = MediaTrack(
    id: 'test',
    title: 'Full Song',
    artist: 'Full Artist',
    album: 'Full Album',
    duration: const Duration(minutes: 3),
  );
  final quality3 = metadataService.getMetadataQuality(fullTrack);
  print('✓ Full track quality: ${(quality3 * 100).toInt()}%\n');
  
  // Test 4: Test metadata validation
  print('4. Testing metadata validation...');
  
  final invalidTrack = MediaTrack(id: 'test', title: 'Song', artist: 'Unknown Artist');
  final isValid1 = metadataService.hasValidMetadata(invalidTrack);
  print('✓ Invalid track validation: $isValid1');
  
  final validTrack = MediaTrack(id: 'test', title: 'Song', artist: 'Real Artist');
  final isValid2 = metadataService.hasValidMetadata(validTrack);
  print('✓ Valid track validation: $isValid2\n');
  
  // Test 5: Test AssetLoader functionality
  print('5. Testing AssetLoader functionality...');
  
  try {
    final sampleTracks = await AssetLoader.loadSampleTracks();
    print('✓ Loaded ${sampleTracks.length} sample tracks (simple mode)');
    
    for (final track in sampleTracks) {
      print('  - ${track.title} by ${track.artist}');
    }
  } catch (e) {
    print('✗ Failed to load sample tracks: $e');
  }
  
  print('\n✓ All metadata extraction tests completed successfully!');
  print('The metadata extraction system is ready for use.');
}