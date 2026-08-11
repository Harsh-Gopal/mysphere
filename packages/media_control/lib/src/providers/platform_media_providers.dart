import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:core/core.dart' as core;
import '../domain/repositories/media_repository.dart';
import '../data/repositories/media_repository_impl.dart';
import '../data/datasources/local_media_datasource.dart';
import '../data/datasources/remote_media_datasource.dart';
import '../mock_media_repository.dart';
import '../bridge_media_repository.dart';

// Local media data source provider
final localMediaDataSourceProvider = Provider<LocalMediaDataSource>((ref) {
  return LocalMediaDataSourceImpl();
});

// Remote media data source provider (stubbed for now)
final remoteMediaDataSourceProvider = Provider<RemoteMediaDataSource>((ref) {
  return RemoteMediaDataSourceImpl();
});

// Platform-specific media repository provider
final platformMediaRepositoryProvider = Provider<MediaRepository>((ref) {
  // Use real audio player for supported platforms
  if (Platform.isAndroid || Platform.isMacOS || Platform.isWindows) {
    return MediaRepositoryImpl(
      localDataSource: ref.watch(localMediaDataSourceProvider),
      remoteDataSource: ref.watch(remoteMediaDataSourceProvider),
    );
  }
  
  // Fallback to mock for unsupported platforms
  return MockMediaRepository();
});

// Mock repository provider for testing
final mockMediaRepositoryProvider = Provider<MediaRepository>((ref) {
  return MockMediaRepository();
});

// Bridge repository provider that adapts media_control.MediaRepository to core.MediaRepository
final bridgeMediaRepositoryProvider = Provider<core.MediaRepository>((ref) {
  return BridgeMediaRepository(ref.watch(platformMediaRepositoryProvider));
});