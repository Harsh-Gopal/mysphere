import 'package:flutter/services.dart';
import 'package:core/core.dart';
import '../domain/entities/media_state.dart';
import '../exceptions/media_control_exceptions.dart';

/// Platform channel for media control operations
/// Handles communication with native platform code
class MediaPlatformChannel {
  static const MethodChannel _channel = MethodChannel('com.crossdevice.media_control');
  static const EventChannel _eventChannel = EventChannel('com.crossdevice.media_control/events');

  /// Get current media state from platform
  static Future<MediaState> getCurrentMediaState(String deviceId) async {
    try {
      final result = await _channel.invokeMethod<Map<String, dynamic>>('getCurrentMediaState');
      AppLogger.debug('Retrieved media state from platform');
      
      if (result == null) {
        return MediaState.empty(deviceId);
      }
      
      return MediaState(
        isPlaying: result['isPlaying'] as bool? ?? false,
        volume: (result['volume'] as num?)?.toDouble() ?? 0.5,
        trackTitle: result['trackTitle'] as String? ?? 'No media playing',
        artist: result['artist'] as String? ?? 'Unknown',
        position: Duration(milliseconds: result['position'] as int? ?? 0),
        duration: Duration(milliseconds: result['duration'] as int? ?? 0),
        deviceId: deviceId,
        lastUpdated: DateTime.now(),
        albumArt: result['albumArt'] as String?,
        albumName: result['albumName'] as String?,
      );
    } on PlatformException catch (e, stackTrace) {
      AppLogger.error('Platform error getting media state', e, stackTrace);
      throw MediaControlException('Failed to get media state: ${e.message}', e);
    }
  }

  /// Play media on platform
  static Future<void> play() async {
    try {
      await _channel.invokeMethod('play');
      AppLogger.debug('Play command sent to platform');
    } on PlatformException catch (e, stackTrace) {
      AppLogger.error('Platform error playing media', e, stackTrace);
      throw MediaControlException('Failed to play media: ${e.message}', e);
    }
  }

  /// Pause media on platform
  static Future<void> pause() async {
    try {
      await _channel.invokeMethod('pause');
      AppLogger.debug('Pause command sent to platform');
    } on PlatformException catch (e, stackTrace) {
      AppLogger.error('Platform error pausing media', e, stackTrace);
      throw MediaControlException('Failed to pause media: ${e.message}', e);
    }
  }

  /// Skip to next track on platform
  static Future<void> next() async {
    try {
      await _channel.invokeMethod('next');
      AppLogger.debug('Next track command sent to platform');
    } on PlatformException catch (e, stackTrace) {
      AppLogger.error('Platform error skipping to next track', e, stackTrace);
      throw MediaControlException('Failed to skip to next track: ${e.message}', e);
    }
  }

  /// Skip to previous track on platform
  static Future<void> previous() async {
    try {
      await _channel.invokeMethod('previous');
      AppLogger.debug('Previous track command sent to platform');
    } on PlatformException catch (e, stackTrace) {
      AppLogger.error('Platform error skipping to previous track', e, stackTrace);
      throw MediaControlException('Failed to skip to previous track: ${e.message}', e);
    }
  }

  /// Set volume on platform (0.0 to 1.0)
  static Future<void> setVolume(double volume) async {
    try {
      await _channel.invokeMethod('setVolume', {'volume': volume});
      AppLogger.debug('Set volume command sent to platform: $volume');
    } on PlatformException catch (e, stackTrace) {
      AppLogger.error('Platform error setting volume', e, stackTrace);
      throw MediaControlException('Failed to set volume: ${e.message}', e);
    }
  }

  /// Seek to specific position on platform
  static Future<void> seekTo(Duration position) async {
    try {
      await _channel.invokeMethod('seekTo', {'position': position.inMilliseconds});
      AppLogger.debug('Seek command sent to platform: ${position.inMilliseconds}ms');
    } on PlatformException catch (e, stackTrace) {
      AppLogger.error('Platform error seeking', e, stackTrace);
      throw MediaControlException('Failed to seek: ${e.message}', e);
    }
  }

  /// Start monitoring media state changes
  static Future<void> startMonitoring() async {
    try {
      await _channel.invokeMethod('startMonitoring');
      AppLogger.info('Started media state monitoring on platform');
    } on PlatformException catch (e, stackTrace) {
      AppLogger.error('Platform error starting monitoring', e, stackTrace);
      throw MediaControlException('Failed to start monitoring: ${e.message}', e);
    }
  }

  /// Stop monitoring media state changes
  static Future<void> stopMonitoring() async {
    try {
      await _channel.invokeMethod('stopMonitoring');
      AppLogger.info('Stopped media state monitoring on platform');
    } on PlatformException catch (e, stackTrace) {
      AppLogger.error('Platform error stopping monitoring', e, stackTrace);
      throw MediaControlException('Failed to stop monitoring: ${e.message}', e);
    }
  }

  /// Stream of media state change events from platform
  static Stream<MediaState> getMediaStateStream(String deviceId) {
    return _eventChannel.receiveBroadcastStream().map((event) {
      AppLogger.debug('Received media state event from platform');
      
      final data = event as Map<String, dynamic>;
      return MediaState(
        isPlaying: data['isPlaying'] as bool? ?? false,
        volume: (data['volume'] as num?)?.toDouble() ?? 0.5,
        trackTitle: data['trackTitle'] as String? ?? 'No media playing',
        artist: data['artist'] as String? ?? 'Unknown',
        position: Duration(milliseconds: data['position'] as int? ?? 0),
        duration: Duration(milliseconds: data['duration'] as int? ?? 0),
        deviceId: deviceId,
        lastUpdated: DateTime.now(),
        albumArt: data['albumArt'] as String?,
        albumName: data['albumName'] as String?,
      );
    }).handleError((error) {
      AppLogger.error('Error in media state event stream', error);
      throw MediaControlException('Media state event stream error: $error', error);
    });
  }
}