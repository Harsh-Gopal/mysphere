import 'dart:async';
import 'dart:io';

import 'package:core/core.dart';
import 'package:flutter/services.dart';

class MediaControlChannel {
  static const MethodChannel _channel = MethodChannel(AppConstants.mediaControlChannel);
  
  static final StreamController<MediaState> _stateController = 
      StreamController<MediaState>.broadcast();
  
  static Stream<MediaState> get stateStream => _stateController.stream;
  
  static MediaState _currentState = const MediaState();
  static MediaState get currentState => _currentState;

  static Future<void> initialize() async {
    _channel.setMethodCallHandler(_handleMethodCall);
    
    // Initialize platform-specific media control with platform detection
    try {
      await _channel.invokeMethod('initialize', {
        'platform': _getPlatformIdentifier(),
        'capabilities': _getPlatformCapabilities(),
      });
    } on PlatformException catch (e) {
      // Log error in debug mode, handle gracefully in production
      assert(() {
        print('Failed to initialize media control: ${e.message}');
        return true;
      }());
      
      // Throw MediaPlatformException for proper error handling
      throw MediaPlatformException(e);
    }
  }

  static String _getPlatformIdentifier() {
    if (Platform.isMacOS) return 'macos';
    if (Platform.isWindows) return 'windows';
    if (Platform.isAndroid) return 'android';
    if (Platform.isIOS) return 'ios';
    return 'unknown';
  }

  static Map<String, dynamic> _getPlatformCapabilities() {
    final capabilities = <String, dynamic>{
      'supportsRemoteControl': true,
      'supportsSystemVolumeControl': true,
      'supportsMediaSession': false,
      'supportsNotificationControls': false,
    };

    if (Platform.isMacOS) {
      capabilities.addAll({
        'supportsRemoteControl': true,
        'supportsSystemVolumeControl': true,
        'supportsMediaSession': true,
        'supportsNotificationControls': true,
        'framework': 'AVFoundation',
      });
    } else if (Platform.isWindows) {
      capabilities.addAll({
        'supportsRemoteControl': false,
        'supportsSystemVolumeControl': true,
        'supportsMediaSession': false,
        'supportsNotificationControls': false,
        'framework': 'Win32',
      });
    } else if (Platform.isAndroid) {
      capabilities.addAll({
        'supportsRemoteControl': true,
        'supportsSystemVolumeControl': true,
        'supportsMediaSession': true,
        'supportsNotificationControls': true,
        'framework': 'MediaSession',
      });
    }

    return capabilities;
  }

  static Future<dynamic> _handleMethodCall(MethodCall call) async {
    switch (call.method) {
      case 'onMediaStateChanged':
        _handleMediaStateChanged(call.arguments);
      case 'onPlatformError':
        _handlePlatformError(call.arguments);
      default:
        throw MissingPluginException('No implementation found for method ${call.method}');
    }
  }

  static void _handleMediaStateChanged(dynamic arguments) {
    if (arguments is Map<String, dynamic>) {
      final state = _parseMediaState(arguments);
      _currentState = state;
      _stateController.add(state);
    }
  }

  static void _handlePlatformError(dynamic arguments) {
    if (arguments is Map<String, dynamic>) {
      final error = arguments['error'] as String?;
      final code = arguments['code'] as String?;
      print('Platform error [$code]: $error');
      
      // Emit error state
      final errorState = _currentState.copyWith(
        playbackState: PlaybackState.stopped,
      );
      _currentState = errorState;
      _stateController.add(errorState);
    }
  }

  static MediaState _parseMediaState(Map<String, dynamic> data) {
    return MediaState(
      playbackState: _parsePlaybackState(data['playbackState'] as String?),
      volume: (data['volume'] as num?)?.toDouble() ?? 0.5,
      position: Duration(milliseconds: data['position'] as int? ?? 0),
      duration: Duration(milliseconds: data['duration'] as int? ?? 0),
      isShuffleEnabled: data['isShuffleEnabled'] as bool? ?? false,
      isRepeatEnabled: data['isRepeatEnabled'] as bool? ?? false,
      currentTrack: data['currentTrack'] != null 
          ? _parseMediaTrack(data['currentTrack'] as Map<String, dynamic>)
          : null,
    );
  }

  static PlaybackState _parsePlaybackState(String? state) {
    switch (state) {
      case 'playing':
        return PlaybackState.playing;
      case 'paused':
        return PlaybackState.paused;
      case 'loading':
        return PlaybackState.loading;
      default:
        return PlaybackState.stopped;
    }
  }

  static MediaTrack _parseMediaTrack(Map<String, dynamic> data) {
    return MediaTrack(
      id: data['id'] as String? ?? '',
      title: data['title'] as String? ?? 'Unknown',
      artist: data['artist'] as String? ?? 'Unknown Artist',
      album: data['album'] as String?,
      duration: data['duration'] != null 
          ? Duration(milliseconds: data['duration'] as int)
          : null,
      artworkUrl: data['artworkUrl'] as String?,
      assetPath: data['assetPath'] as String?,
    );
  }

  static Future<void> play() async {
    try {
      await _channel.invokeMethod('play');
    } on PlatformException catch (e) {
      throw MediaPlatformException(e);
    }
  }

  static Future<void> pause() async {
    try {
      await _channel.invokeMethod('pause');
    } on PlatformException catch (e) {
      throw MediaPlatformException(e);
    }
  }

  static Future<void> stop() async {
    try {
      await _channel.invokeMethod('stop');
    } on PlatformException catch (e) {
      throw MediaPlatformException(e);
    }
  }

  static Future<void> next() async {
    try {
      await _channel.invokeMethod('next');
    } on PlatformException catch (e) {
      throw MediaPlatformException(e);
    }
  }

  static Future<void> previous() async {
    try {
      await _channel.invokeMethod('previous');
    } on PlatformException catch (e) {
      throw MediaPlatformException(e);
    }
  }

  static Future<void> setVolume(double volume) async {
    try {
      await _channel.invokeMethod('setVolume', {'volume': volume});
    } on PlatformException catch (e) {
      throw MediaPlatformException(e);
    }
  }

  static Future<void> seek(Duration position) async {
    try {
      await _channel.invokeMethod('seek', {'position': position.inMilliseconds});
    } on PlatformException catch (e) {
      throw MediaPlatformException(e);
    }
  }

  static Future<void> toggleShuffle() async {
    try {
      await _channel.invokeMethod('toggleShuffle');
    } on PlatformException catch (e) {
      throw MediaPlatformException(e);
    }
  }

  static Future<void> toggleRepeat() async {
    try {
      await _channel.invokeMethod('toggleRepeat');
    } on PlatformException catch (e) {
      throw MediaPlatformException(e);
    }
  }

  static Future<void> loadTrack(MediaTrack track) async {
    try {
      final trackData = {
        'id': track.id,
        'title': track.title,
        'artist': track.artist,
        'album': track.album,
        'duration': track.duration?.inMilliseconds,
        'assetPath': track.assetPath,
        'artworkUrl': track.artworkUrl,
      };
      await _channel.invokeMethod('loadTrack', trackData);
    } on PlatformException catch (e) {
      throw MediaPlatformException(e);
    }
  }

  static Future<Map<String, dynamic>> getPlatformInfo() async {
    try {
      final result = await _channel.invokeMethod('getPlatformInfo');
      return Map<String, dynamic>.from(result as Map);
    } on PlatformException catch (e) {
      throw MediaPlatformException(e);
    }
  }

  static Future<void> dispose() async {
    try {
      await _channel.invokeMethod('dispose');
      await _stateController.close();
    } on PlatformException catch (e) {
      throw MediaPlatformException(e);
    }
  }
}