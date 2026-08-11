import 'package:flutter/services.dart';
import 'package:core/core.dart';

/// Platform channel for clipboard operations
/// Handles communication with native platform code
class ClipboardPlatformChannel {
  static const MethodChannel _channel = MethodChannel('com.crossdevice.clipboard');
  static const EventChannel _eventChannel = EventChannel('com.crossdevice.clipboard/events');

  /// Get current clipboard content from platform
  static Future<String?> getClipboardContent() async {
    try {
      final result = await _channel.invokeMethod<String>('getClipboard');
      AppLogger.debug('Retrieved clipboard content from platform');
      return result;
    } on PlatformException catch (e, stackTrace) {
      AppLogger.error('Platform error getting clipboard', e, stackTrace);
      throw PlatformChannelException('Failed to get clipboard: ${e.message}', e);
    }
  }

  /// Set clipboard content on platform
  static Future<void> setClipboardContent(String content) async {
    try {
      await _channel.invokeMethod('setClipboard', {'content': content});
      AppLogger.debug('Set clipboard content on platform');
    } on PlatformException catch (e, stackTrace) {
      AppLogger.error('Platform error setting clipboard', e, stackTrace);
      throw PlatformChannelException('Failed to set clipboard: ${e.message}', e);
    }
  }

  /// Start monitoring clipboard changes
  static Future<void> startMonitoring() async {
    try {
      await _channel.invokeMethod('startMonitoring');
      AppLogger.info('Started clipboard monitoring on platform');
    } on PlatformException catch (e, stackTrace) {
      AppLogger.error('Platform error starting monitoring', e, stackTrace);
      throw PlatformChannelException('Failed to start monitoring: ${e.message}', e);
    }
  }

  /// Stop monitoring clipboard changes
  static Future<void> stopMonitoring() async {
    try {
      await _channel.invokeMethod('stopMonitoring');
      AppLogger.info('Stopped clipboard monitoring on platform');
    } on PlatformException catch (e, stackTrace) {
      AppLogger.error('Platform error stopping monitoring', e, stackTrace);
      throw PlatformChannelException('Failed to stop monitoring: ${e.message}', e);
    }
  }

  /// Stream of clipboard change events from platform
  static Stream<String> get clipboardEventStream {
    return _eventChannel.receiveBroadcastStream().map((event) {
      AppLogger.debug('Received clipboard event from platform');
      return event.toString();
    }).handleError((error) {
      AppLogger.error('Error in clipboard event stream', error);
      throw PlatformChannelException('Clipboard event stream error: $error', error);
    });
  }
}