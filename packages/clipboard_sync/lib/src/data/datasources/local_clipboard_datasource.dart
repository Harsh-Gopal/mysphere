import 'dart:async';
import 'package:core/core.dart';
import '../../domain/entities/clipboard_content.dart';
import '../../platform/clipboard_platform_channel.dart';

/// Local data source for clipboard operations
/// Handles platform-specific clipboard access
abstract class LocalClipboardDataSource {
  Stream<ClipboardContent> get clipboardStream;
  Future<ClipboardContent?> getCurrentClipboard();
  Future<void> setClipboard(ClipboardContent content);
  Future<void> startMonitoring();
  Future<void> stopMonitoring();
}

class LocalClipboardDataSourceImpl implements LocalClipboardDataSource {
  LocalClipboardDataSourceImpl(this._deviceId);

  final String _deviceId;
  StreamController<ClipboardContent>? _streamController;
  StreamSubscription<String>? _platformSubscription;

  @override
  Stream<ClipboardContent> get clipboardStream {
    _streamController ??= StreamController<ClipboardContent>.broadcast();
    return _streamController!.stream;
  }

  @override
  Future<ClipboardContent?> getCurrentClipboard() async {
    try {
      final content = await ClipboardPlatformChannel.getClipboardContent();
      if (content == null || content.isEmpty) return null;

      return ClipboardContent(
        id: DeviceIdGenerator.generateUuid(),
        deviceId: _deviceId,
        type: ClipboardContentType.text,
        content: content,
        timestamp: DateTime.now(),
      );
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get current clipboard', e, stackTrace);
      rethrow;
    }
  }

  @override
  Future<void> setClipboard(ClipboardContent content) async {
    try {
      await ClipboardPlatformChannel.setClipboardContent(content.content);
      AppLogger.debug('Set clipboard content locally: ${content.id}');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to set clipboard locally', e, stackTrace);
      rethrow;
    }
  }

  @override
  Future<void> startMonitoring() async {
    try {
      await ClipboardPlatformChannel.startMonitoring();
      
      // Listen to platform clipboard events
      _platformSubscription = ClipboardPlatformChannel.clipboardEventStream.listen(
        (content) {
          final clipboardContent = ClipboardContent(
            id: DeviceIdGenerator.generateUuid(),
            deviceId: _deviceId,
            type: ClipboardContentType.text,
            content: content,
            timestamp: DateTime.now(),
          );
          
          _streamController?.add(clipboardContent);
          AppLogger.debug('Clipboard change detected: ${clipboardContent.id}');
        },
        onError: (error) {
          AppLogger.error('Error in platform clipboard stream', error);
          _streamController?.addError(error);
        },
      );
      
      AppLogger.info('Started local clipboard monitoring');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to start local clipboard monitoring', e, stackTrace);
      rethrow;
    }
  }

  @override
  Future<void> stopMonitoring() async {
    try {
      await _platformSubscription?.cancel();
      _platformSubscription = null;
      
      await ClipboardPlatformChannel.stopMonitoring();
      AppLogger.info('Stopped local clipboard monitoring');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to stop local clipboard monitoring', e, stackTrace);
      rethrow;
    }
  }

  void dispose() {
    _platformSubscription?.cancel();
    _streamController?.close();
  }
}