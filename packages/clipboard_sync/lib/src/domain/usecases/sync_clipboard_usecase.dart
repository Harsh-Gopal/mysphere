import 'package:core/core.dart';
import '../entities/clipboard_content.dart';
import '../repositories/clipboard_repository.dart';

/// Use case for syncing clipboard content across devices
class SyncClipboardUseCase {
  const SyncClipboardUseCase(this._repository);

  final ClipboardRepository _repository;

  /// Sync current clipboard content to other devices
  Future<void> syncCurrentClipboard(String deviceId) async {
    try {
      AppLogger.debug('Starting clipboard sync from device: $deviceId');
      
      final currentContent = await _repository.getCurrentClipboard();
      if (currentContent == null) {
        AppLogger.warning('No clipboard content to sync');
        return;
      }

      await _repository.syncClipboard(currentContent);
      AppLogger.info('Clipboard synced successfully');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to sync clipboard', e, stackTrace);
      throw SyncException('Failed to sync clipboard: $e', e);
    }
  }

  /// Sync specific clipboard content
  Future<void> syncClipboard(ClipboardContent content) async {
    try {
      AppLogger.debug('Syncing clipboard content: ${content.id}');
      await _repository.syncClipboard(content);
      AppLogger.info('Clipboard content synced: ${content.id}');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to sync clipboard content', e, stackTrace);
      throw SyncException('Failed to sync clipboard content: $e', e);
    }
  }
}