import 'package:core/core.dart';
import '../entities/clipboard_content.dart';
import '../repositories/clipboard_repository.dart';

/// Use case for getting clipboard content stream
class GetClipboardStreamUseCase {
  const GetClipboardStreamUseCase(this._repository);

  final ClipboardRepository _repository;

  /// Get stream of clipboard changes from all devices
  Stream<ClipboardContent> call() {
    AppLogger.debug('Starting clipboard stream');
    return _repository.clipboardStream.handleError((error, stackTrace) {
      AppLogger.error('Error in clipboard stream', error, stackTrace);
      throw SyncException('Clipboard stream error: $error', error);
    });
  }

  /// Start monitoring clipboard changes
  Future<void> startMonitoring() async {
    try {
      AppLogger.info('Starting clipboard monitoring');
      await _repository.startMonitoring();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to start clipboard monitoring', e, stackTrace);
      throw SyncException('Failed to start clipboard monitoring: $e', e);
    }
  }

  /// Stop monitoring clipboard changes
  Future<void> stopMonitoring() async {
    try {
      AppLogger.info('Stopping clipboard monitoring');
      await _repository.stopMonitoring();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to stop clipboard monitoring', e, stackTrace);
      throw SyncException('Failed to stop clipboard monitoring: $e', e);
    }
  }
}