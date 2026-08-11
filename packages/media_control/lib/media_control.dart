library media_control;

// Data layer
export 'src/data/repositories/media_repository_impl.dart';
export 'src/data/datasources/local_media_datasource.dart';
export 'src/data/datasources/remote_media_datasource.dart';

// Domain layer
export 'src/domain/repositories/media_repository.dart';

// Platform implementations (legacy - will be deprecated)
export 'src/platform_media_repository.dart';
export 'src/mock_media_repository.dart';
export 'src/real_media_repository.dart';
export 'src/sync_media_repository.dart';

// Bridge repository
export 'src/bridge_media_repository.dart';

// Platform channels
export 'src/platform_channels/media_control_channel.dart';

// Providers
export 'src/providers/platform_media_providers.dart';