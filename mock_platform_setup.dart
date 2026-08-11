// Mock Platform Channel Setup for Development
// Add this to your main.dart files to test UI without native implementations

import 'package:flutter/services.dart';

void setupMockPlatformChannels() {
  // Mock Clipboard Sync Platform Channel
  const MethodChannel('clipboard_sync')
      .setMockMethodCallHandler((MethodCall methodCall) async {
    print('📋 Mock Clipboard Call: ${methodCall.method}');
    
    switch (methodCall.method) {
      case 'getClipboard':
        return 'Mock clipboard content - ${DateTime.now().millisecondsSinceEpoch}';
      
      case 'setClipboard':
        final content = methodCall.arguments as String?;
        print('📋 Setting clipboard to: $content');
        return true;
      
      case 'startMonitoring':
        print('📋 Started clipboard monitoring');
        return true;
      
      case 'stopMonitoring':
        print('📋 Stopped clipboard monitoring');
        return true;
      
      default:
        throw PlatformException(
          code: 'UNIMPLEMENTED',
          message: 'Method ${methodCall.method} not implemented in mock',
        );
    }
  });

  // Mock Media Control Platform Channel
  const MethodChannel('media_control')
      .setMockMethodCallHandler((MethodCall methodCall) async {
    print('🎵 Mock Media Call: ${methodCall.method}');
    
    switch (methodCall.method) {
      case 'play':
        print('🎵 Playing media');
        return true;
      
      case 'pause':
        print('🎵 Pausing media');
        return true;
      
      case 'nextTrack':
        print('🎵 Next track');
        return true;
      
      case 'previousTrack':
        print('🎵 Previous track');
        return true;
      
      case 'setVolume':
        final volume = methodCall.arguments as double?;
        print('🎵 Setting volume to: $volume');
        return true;
      
      case 'getMediaInfo':
        return {
          'title': 'Mock Song Title',
          'artist': 'Mock Artist Name',
          'album': 'Mock Album',
          'isPlaying': false,
          'volume': 0.7,
          'duration': 180000, // 3 minutes in milliseconds
          'position': 45000,  // 45 seconds in milliseconds
        };
      
      case 'getCurrentVolume':
        return 0.7;
      
      case 'isPlaying':
        return false;
      
      default:
        throw PlatformException(
          code: 'UNIMPLEMENTED',
          message: 'Method ${methodCall.method} not implemented in mock',
        );
    }
  });

  print('🔧 Mock platform channels initialized');
}

// Example usage in main.dart:
/*
void main() {
  // Setup mock channels for development
  setupMockPlatformChannels();
  
  runApp(
    const ProviderScope(
      child: CrossDeviceSyncMobileApp(),
    ),
  );
}
*/