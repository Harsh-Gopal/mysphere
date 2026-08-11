import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:core/core.dart';
import '../../domain/entities/clipboard_content.dart';
import '../../domain/repositories/clipboard_repository.dart';
import '../../domain/usecases/sync_clipboard_usecase.dart';
import '../../domain/usecases/get_clipboard_stream_usecase.dart';
import '../../data/repositories/clipboard_repository_impl.dart';
import '../../data/datasources/local_clipboard_datasource.dart';
import '../../data/datasources/remote_clipboard_datasource.dart';

// Device ID provider - in real app, this would be persistent
final deviceIdProvider = Provider<String>((ref) {
  return DeviceIdGenerator.generate();
});

// Sync mode provider - configurable
final syncModeProvider = StateProvider<SyncMode>((ref) {
  return SyncMode.local; // Default to local sync
});

// Data source providers
final localClipboardDataSourceProvider = Provider<LocalClipboardDataSource>((ref) {
  final deviceId = ref.watch(deviceIdProvider);
  return LocalClipboardDataSourceImpl(deviceId);
});

final remoteClipboardDataSourceProvider = Provider<RemoteClipboardDataSource>((ref) {
  final syncMode = ref.watch(syncModeProvider);
  final deviceId = ref.watch(deviceIdProvider);
  return RemoteClipboardDataSourceImpl(
    syncMode: syncMode,
    deviceId: deviceId,
  );
});

// Repository provider
final clipboardRepositoryProvider = Provider<ClipboardRepository>((ref) {
  final localDataSource = ref.watch(localClipboardDataSourceProvider);
  final remoteDataSource = ref.watch(remoteClipboardDataSourceProvider);
  
  return ClipboardRepositoryImpl(
    localDataSource: localDataSource,
    remoteDataSource: remoteDataSource,
  );
});

// Use case providers
final syncClipboardUseCaseProvider = Provider<SyncClipboardUseCase>((ref) {
  final repository = ref.watch(clipboardRepositoryProvider);
  return SyncClipboardUseCase(repository);
});

final getClipboardStreamUseCaseProvider = Provider<GetClipboardStreamUseCase>((ref) {
  final repository = ref.watch(clipboardRepositoryProvider);
  return GetClipboardStreamUseCase(repository);
});

// Clipboard state providers
final clipboardStreamProvider = StreamProvider<ClipboardContent>((ref) {
  final useCase = ref.watch(getClipboardStreamUseCaseProvider);
  return useCase();
});

final clipboardHistoryProvider = FutureProvider<List<ClipboardContent>>((ref) {
  final repository = ref.watch(clipboardRepositoryProvider);
  return repository.getClipboardHistory();
});

final currentClipboardProvider = FutureProvider<ClipboardContent?>((ref) {
  final repository = ref.watch(clipboardRepositoryProvider);
  return repository.getCurrentClipboard();
});

// Clipboard controller for UI actions
final clipboardControllerProvider = StateNotifierProvider<ClipboardController, ClipboardState>((ref) {
  final repository = ref.watch(clipboardRepositoryProvider);
  final syncUseCase = ref.watch(syncClipboardUseCaseProvider);
  final streamUseCase = ref.watch(getClipboardStreamUseCaseProvider);
  final deviceId = ref.watch(deviceIdProvider);
  
  return ClipboardController(
    repository: repository,
    syncUseCase: syncUseCase,
    streamUseCase: streamUseCase,
    deviceId: deviceId,
  );
});

// Clipboard state
class ClipboardState {
  const ClipboardState({
    this.isMonitoring = false,
    this.isLoading = false,
    this.error,
  });

  final bool isMonitoring;
  final bool isLoading;
  final String? error;

  ClipboardState copyWith({
    bool? isMonitoring,
    bool? isLoading,
    String? error,
  }) {
    return ClipboardState(
      isMonitoring: isMonitoring ?? this.isMonitoring,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

// Clipboard controller
class ClipboardController extends StateNotifier<ClipboardState> {
  ClipboardController({
    required ClipboardRepository repository,
    required SyncClipboardUseCase syncUseCase,
    required GetClipboardStreamUseCase streamUseCase,
    required String deviceId,
  }) : _repository = repository,
       _syncUseCase = syncUseCase,
       _streamUseCase = streamUseCase,
       _deviceId = deviceId,
       super(const ClipboardState());

  final ClipboardRepository _repository;
  final SyncClipboardUseCase _syncUseCase;
  final GetClipboardStreamUseCase _streamUseCase;
  final String _deviceId;

  Future<void> startMonitoring() async {
    if (state.isMonitoring) return;

    state = state.copyWith(isLoading: true, error: null);
    
    try {
      await _streamUseCase.startMonitoring();
      state = state.copyWith(isMonitoring: true, isLoading: false);
      AppLogger.info('Clipboard monitoring started via controller');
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
      AppLogger.info('Clipboard monitoring stopped via controller');
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to stop monitoring: $e',
      );
      AppLogger.error('Failed to stop monitoring via controller', e);
    }
  }

  Future<void> syncCurrentClipboard() async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      await _syncUseCase.syncCurrentClipboard(_deviceId);
      state = state.copyWith(isLoading: false);
      AppLogger.info('Current clipboard synced via controller');
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to sync clipboard: $e',
      );
      AppLogger.error('Failed to sync clipboard via controller', e);
    }
  }

  Future<void> setClipboard(String content) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final clipboardContent = ClipboardContent(
        id: DeviceIdGenerator.generateUuid(),
        deviceId: _deviceId,
        type: ClipboardContentType.text,
        content: content,
        timestamp: DateTime.now(),
      );
      
      await _repository.setClipboard(clipboardContent);
      state = state.copyWith(isLoading: false);
      AppLogger.info('Clipboard set via controller');
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to set clipboard: $e',
      );
      AppLogger.error('Failed to set clipboard via controller', e);
    }
  }

  Future<void> clearHistory() async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      await _repository.clearHistory();
      state = state.copyWith(isLoading: false);
      AppLogger.info('Clipboard history cleared via controller');
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to clear history: $e',
      );
      AppLogger.error('Failed to clear history via controller', e);
    }
  }
}