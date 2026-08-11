import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:core/core.dart';
import '../../domain/entities/media_state.dart';
import '../../domain/repositories/media_repository.dart';
import '../../domain/usecases/play_media_usecase.dart';
import '../../domain/usecases/pause_media_usecase.dart';
import '../../domain/usecases/next_track_usecase.dart';
import '../../domain/usecases/previous_track_usecase.dart';
import '../../domain/usecases/set_volume_usecase.dart';
import '../../domain/usecases/get_media_state_stream_usecase.dart';
import '../../data/repositories/media_repository_impl.dart';
import '../../data/datasources/local_media_datasource.dart';
import '../../data/datasources/remote_media_datasource.dart';

// Device ID provider - shared with clipboard module
final deviceIdProvider = Provider<String>((ref) {
  return DeviceIdGenerator.generate();
});

// Sync mode provider - configurable
final syncModeProvider = StateProvider<SyncMode>((ref) {
  return SyncMode.local; // Default to local sync
});

// Data source providers
final localMediaDataSourceProvider = Provider<LocalMediaDataSource>((ref) {
  final deviceId = ref.watch(deviceIdProvider);
  return LocalMediaDataSourceImpl(deviceId);
});

final remoteMediaDataSourceProvider = Provider<RemoteMediaDataSource>((ref) {
  final syncMode = ref.watch(syncModeProvider);
  final deviceId = ref.watch(deviceIdProvider);
  return RemoteMediaDataSourceImpl(
    syncMode: syncMode,
    deviceId: deviceId,
  );
});

// Repository provider
final mediaRepositoryProvider = Provider<MediaRepository>((ref) {
  final localDataSource = ref.watch(localMediaDataSourceProvider);
  final remoteDataSource = ref.watch(remoteMediaDataSourceProvider);
  
  return MediaRepositoryImpl(
    localDataSource: localDataSource,
    remoteDataSource: remoteDataSource,
  );
});

// Use case providers
final playMediaUseCaseProvider = Provider<PlayMediaUseCase>((ref) {
  final repository = ref.watch(mediaRepositoryProvider);
  return PlayMediaUseCase(repository);
});

final pauseMediaUseCaseProvider = Provider<PauseMediaUseCase>((ref) {
  final repository = ref.watch(mediaRepositoryProvider);
  return PauseMediaUseCase(repository);
});

final nextTrackUseCaseProvider = Provider<NextTrackUseCase>((ref) {
  final repository = ref.watch(mediaRepositoryProvider);
  return NextTrackUseCase(repository);
});

final previousTrackUseCaseProvider = Provider<PreviousTrackUseCase>((ref) {
  final repository = ref.watch(mediaRepositoryProvider);
  return PreviousTrackUseCase(repository);
});

final setVolumeUseCaseProvider = Provider<SetVolumeUseCase>((ref) {
  final repository = ref.watch(mediaRepositoryProvider);
  return SetVolumeUseCase(repository);
});

final getMediaStateStreamUseCaseProvider = Provider<GetMediaStateStreamUseCase>((ref) {
  final repository = ref.watch(mediaRepositoryProvider);
  return GetMediaStateStreamUseCase(repository);
});

// Media state providers
final mediaStateStreamProvider = StreamProvider<MediaState>((ref) {
  final useCase = ref.watch(getMediaStateStreamUseCaseProvider);
  return useCase();
});

final currentMediaStateProvider = FutureProvider<MediaState>((ref) {
  final repository = ref.watch(mediaRepositoryProvider);
  return repository.getCurrentMediaState();
});

// Media controller for UI actions
final mediaControllerProvider = StateNotifierProvider<MediaController, MediaControllerState>((ref) {
  final repository = ref.watch(mediaRepositoryProvider);
  final playUseCase = ref.watch(playMediaUseCaseProvider);
  final pauseUseCase = ref.watch(pauseMediaUseCaseProvider);
  final nextUseCase = ref.watch(nextTrackUseCaseProvider);
  final previousUseCase = ref.watch(previousTrackUseCaseProvider);
  final volumeUseCase = ref.watch(setVolumeUseCaseProvider);
  final streamUseCase = ref.watch(getMediaStateStreamUseCaseProvider);
  
  return MediaController(
    repository: repository,
    playUseCase: playUseCase,
    pauseUseCase: pauseUseCase,
    nextUseCase: nextUseCase,
    previousUseCase: previousUseCase,
    volumeUseCase: volumeUseCase,
    streamUseCase: streamUseCase,
  );
});

// Media controller state
class MediaControllerState {
  const MediaControllerState({
    this.isMonitoring = false,
    this.isLoading = false,
    this.error,
  });

  final bool isMonitoring;
  final bool isLoading;
  final String? error;

  MediaControllerState copyWith({
    bool? isMonitoring,
    bool? isLoading,
    String? error,
  }) {
    return MediaControllerState(
      isMonitoring: isMonitoring ?? this.isMonitoring,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

// Media controller
class MediaController extends StateNotifier<MediaControllerState> {
  MediaController({
    required MediaRepository repository,
    required PlayMediaUseCase playUseCase,
    required PauseMediaUseCase pauseUseCase,
    required NextTrackUseCase nextUseCase,
    required PreviousTrackUseCase previousUseCase,
    required SetVolumeUseCase volumeUseCase,
    required GetMediaStateStreamUseCase streamUseCase,
  }) : _repository = repository,
       _playUseCase = playUseCase,
       _pauseUseCase = pauseUseCase,
       _nextUseCase = nextUseCase,
       _previousUseCase = previousUseCase,
       _volumeUseCase = volumeUseCase,
       _streamUseCase = streamUseCase,
       super(const MediaControllerState());

  final MediaRepository _repository;
  final PlayMediaUseCase _playUseCase;
  final PauseMediaUseCase _pauseUseCase;
  final NextTrackUseCase _nextUseCase;
  final PreviousTrackUseCase _previousUseCase;
  final SetVolumeUseCase _volumeUseCase;
  final GetMediaStateStreamUseCase _streamUseCase;

  Future<void> startMonitoring() async {
    if (state.isMonitoring) return;

    state = state.copyWith(isLoading: true, error: null);
    
    try {
      await _streamUseCase.startMonitoring();
      state = state.copyWith(isMonitoring: true, isLoading: false);
      AppLogger.info('Media monitoring started via controller');
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to start monitoring: $e',
      );
      AppLogger.error('Failed to start monitoring via controller', e);
    }
  }

  Future<void> stopMonitoring() async {
    if (!state.isMonitoring) return;

    state = state.copyWith(isLoading: true, error: null);
    
    try {
      await _streamUseCase.stopMonitoring();
      state = state.copyWith(isMonitoring: false, isLoading: false);
      AppLogger.info('Media monitoring stopped via controller');
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to stop monitoring: $e',
      );
      AppLogger.error('Failed to stop monitoring via controller', e);
    }
  }

  Future<void> play() async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      await _playUseCase.playAndSync();
      state = state.copyWith(isLoading: false);
      AppLogger.info('Media played via controller');
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to play media: $e',
      );
      AppLogger.error('Failed to play media via controller', e);
    }
  }

  Future<void> pause() async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      await _pauseUseCase.pauseAndSync();
      state = state.copyWith(isLoading: false);
      AppLogger.info('Media paused via controller');
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to pause media: $e',
      );
      AppLogger.error('Failed to pause media via controller', e);
    }
  }

  Future<void> next() async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      await _nextUseCase.nextAndSync();
      state = state.copyWith(isLoading: false);
      AppLogger.info('Next track via controller');
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to skip to next track: $e',
      );
      AppLogger.error('Failed to skip to next track via controller', e);
    }
  }

  Future<void> previous() async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      await _previousUseCase.previousAndSync();
      state = state.copyWith(isLoading: false);
      AppLogger.info('Previous track via controller');
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to skip to previous track: $e',
      );
      AppLogger.error('Failed to skip to previous track via controller', e);
    }
  }

  Future<void> setVolume(double volume) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      await _volumeUseCase.setVolumeAndSync(volume);
      state = state.copyWith(isLoading: false);
      AppLogger.info('Volume set via controller: $volume');
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to set volume: $e',
      );
      AppLogger.error('Failed to set volume via controller', e);
    }
  }
}