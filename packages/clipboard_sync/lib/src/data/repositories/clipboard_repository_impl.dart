import 'dart:async';
import 'package:core/core.dart';
import '../../domain/entities/clipboard_content.dart';
import '../../domain/repositories/clipboard_repository.dart';
import '../datasources/local_clipboard_datasource.dart';
import '../datasources/remote_clipboard_datasource.dart';

/// Implementation of ClipboardRepository
/// Coordinates between local and remote data sources
class ClipboardRepositoryImpl implements ClipboardRepository {
  ClipboardRepositoryImpl({
    required LocalClipboardDataSource localDataSource,
    required RemoteClipboardDataSource remoteDataSource,
  }) : _localDataSource = localDataSource,
       _remoteDataSource = remoteDataSource;

  final LocalClipboardDataSource _localDataSource;
  final RemoteClipboardDataSource _remoteDataSource;
  final StreamController<ClipboardContent> _combinedStreamController = 
      StreamController<ClipboardContent>.broadcast();

  StreamSubscription<ClipboardContent>? _localSubscription;
  StreamSubscription<ClipboardContent>? _remoteSubscription;
  bool _isMonitoring = false;

  @override
  Stream<ClipboardContent> get clipboardStream => _combinedStreamController.stream;

  @override
  Future<ClipboardContent?> getCurrentClipboard() async {
    try {
      return await _localDataSource.getCurrentClipboard();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get current clipboard', e, stackTrace);
      rethrow;
    }
  }

  @override
  Future<void> setClipboard(ClipboardContent content) async {
    try {
      await _localDataSource.setClipboard(content);
      AppLogger.debug('Clipboard set locally: ${content.id}');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to set clipboard', e, stackTrace);
      rethrow;
    }
  }

  @override
  Future<void> syncClipboard(ClipboardContent content) async {
    try {
      await _remoteDataSource.syncClipboard(content);
      AppLogger.debug('Clipboard synced remotely: ${content.id}');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to sync clipboard', e, stackTrace);
      rethrow;
    }
  }

  @override
  Future<List<ClipboardContent>> getClipboardHistory({int limit = 10}) async {
    try {
      return await _remoteDataSource.getClipboardHistory(limit: limit);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get clipboard history', e, stackTrace);
      rethrow;
    }
  }

  @override
  Future<void> clearHistory() async {
    try {
      await _remoteDataSource.clearHistory();
      AppLogger.info('Clipboard history cleared');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to clear clipboard history', e, stackTrace);
      rethrow;
    }
  }

  @override
  Future<void> startMonitoring() async {
    if (_isMonitoring) {
      AppLogger.warning('Clipboard monitoring already started');
      return;
    }

    try {
      // Start local monitoring
      await _localDataSource.startMonitoring();
      
      // Subscribe to local clipboard changes
      _localSubscription = _localDataSource.clipboardStream.listen(
        (content) {
          AppLogger.debug('Local clipboard change: ${content.id}');
          _combinedStreamController.add(content);
          
          // Auto-sync local changes to remote
          _syncClipboard(content);
        },
        onError: (error) {
          AppLogger.error('Error in local clipboard stream', error);
          _combinedStreamController.addError(error);
        },
      );

      // Subscribe to remote clipboard changes
      _remoteSubscription = _remoteDataSource.remoteClipboardStream.listen(
        (content) {
          AppLogger.debug('Remote clipboard change: ${content.id}');
          _combinedStreamController.add(content);
          
          // Apply remote changes locally (but don't sync back)
          _setClipboardLocally(content);
        },
        onError: (error) {
          AppLogger.error('Error in remote clipboard stream', error);
          _combinedStreamController.addError(error);
        },
      );

      _isMonitoring = true;
      AppLogger.info('Clipboard monitoring started');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to start clipboard monitoring', e, stackTrace);
      rethrow;
    }
  }

  @override
  Future<void> stopMonitoring() async {
    if (!_isMonitoring) {
      AppLogger.warning('Clipboard monitoring not started');
      return;
    }

    try {
      await _localSubscription?.cancel();
      await _remoteSubscription?.cancel();
      _localSubscription = null;
      _remoteSubscription = null;

      await _localDataSource.stopMonitoring();
      
      _isMonitoring = false;
      AppLogger.info('Clipboard monitoring stopped');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to stop clipboard monitoring', e, stackTrace);
      rethrow;
    }
  }

  // Helper methods to avoid infinite sync loops
  Future<void> _syncClipboard(ClipboardContent content) async {
    try {
      await _remoteDataSource.syncClipboard(content);
    } catch (e) {
      AppLogger.error('Failed to auto-sync clipboard', e);
      // Don't rethrow - this is background sync
    }
  }

  Future<void> _setClipboardLocally(ClipboardContent content) async {
    try {
      await _localDataSource.setClipboard(content);
    } catch (e) {
      AppLogger.error('Failed to apply remote clipboard locally', e);
      // Don't rethrow - this is background sync
    }
  }

  void dispose() {
    _localSubscription?.cancel();
    _remoteSubscription?.cancel();
    _combinedStreamController.close();
  }
}