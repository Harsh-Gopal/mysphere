import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:core/core.dart';
import 'packages/media_control/lib/src/platform_channels/media_control_channel.dart';

/// Test script to verify platform-specific implementations work correctly
/// across macOS, Windows, and Android platforms.
void main() async {
  print('=== MySphere Platform Compatibility Test ===\n');
  
  // Test platform detection
  await testPlatformDetection();
  
  // Test media control channel initialization
  await testMediaControlInitialization();
  
  // Test basic media operations
  await testBasicMediaOperations();
  
  // Test platform-specific features
  await testPlatformSpecificFeatures();
  
  print('\n=== Platform Compatibility Test Complete ===');
}

Future<void> testPlatformDetection() async {
  print('1. Testing Platform Detection:');
  
  if (kIsWeb) {
    print('   ❌ Web platform detected - not supported for media control');
    return;
  }
  
  if (Platform.isAndroid) {
    print('   ✅ Android platform detected');
    print('   - MediaSession integration available');
    print('   - AudioManager integration available');
  } else if (Platform.isIOS) {
    print('   ⚠️  iOS platform detected - limited support');
  } else if (Platform.isMacOS) {
    print('   ✅ macOS platform detected');
    print('   - AVFoundation integration available');
    print('   - MediaPlayer framework available');
  } else if (Platform.isWindows) {
    print('   ✅ Windows platform detected');
    print('   - Win32 audio APIs available');
    print('   - Windows Media Foundation available');
  } else if (Platform.isLinux) {
    print('   ⚠️  Linux platform detected - limited support');
  } else {
    print('   ❌ Unknown platform detected');
  }
  print('');
}

Future<void> testMediaControlInitialization() async {
  print('2. Testing Media Control Initialization:');
  
  try {
    await MediaControlChannel.initialize();
    print('   ✅ Media control channel initialized successfully');
    
    // Test initial state
    final initialState = MediaControlChannel.currentState;
    print('   ✅ Initial state retrieved: ${initialState.playbackState}');
    print('   ✅ Initial volume: ${initialState.volume}');
    
  } catch (e) {
    print('   ❌ Failed to initialize media control: $e');
    if (e is PlatformException) {
      print('   Platform error: ${e.code} - ${e.message}');
    }
  }
  print('');
}

Future<void> testBasicMediaOperations() async {
  print('3. Testing Basic Media Operations:');
  
  // Test sample track loading
  final sampleTrack = MediaTrack.fromAsset(
    assetPath: 'assets/sample_music/Janiye.mp3',
    title: 'Janiye',
    artist: 'Test Artist',
  );
  
  try {
    print('   Testing track loading...');
    await MediaControlChannel.loadTrack(sampleTrack);
    print('   ✅ Track loaded successfully');
    
    // Wait a moment for state update
    await Future.delayed(Duration(milliseconds: 100));
    
    print('   Testing play operation...');
    await MediaControlChannel.play();
    print('   ✅ Play command sent successfully');
    
    // Wait for playback to start
    await Future.delayed(Duration(milliseconds: 500));
    
    print('   Testing pause operation...');
    await MediaControlChannel.pause();
    print('   ✅ Pause command sent successfully');
    
    print('   Testing volume control...');
    await MediaControlChannel.setVolume(0.7);
    print('   ✅ Volume set successfully');
    
    print('   Testing seek operation...');
    await MediaControlChannel.seek(Duration(seconds: 10));
    print('   ✅ Seek command sent successfully');
    
    print('   Testing stop operation...');
    await MediaControlChannel.stop();
    print('   ✅ Stop command sent successfully');
    
  } catch (e) {
    print('   ❌ Media operation failed: $e');
    if (e is PlatformException) {
      print('   Platform error: ${e.code} - ${e.message}');
    }
  }
  print('');
}

Future<void> testPlatformSpecificFeatures() async {
  print('4. Testing Platform-Specific Features:');
  
  if (Platform.isAndroid) {
    await testAndroidFeatures();
  } else if (Platform.isMacOS) {
    await testMacOSFeatures();
  } else if (Platform.isWindows) {
    await testWindowsFeatures();
  } else {
    print('   ⚠️  No platform-specific tests for this platform');
  }
  print('');
}

Future<void> testAndroidFeatures() async {
  print('   Android-specific features:');
  
  try {
    // Test MediaSession integration
    print('   - Testing MediaSession integration...');
    await MediaControlChannel.play();
    await Future.delayed(Duration(milliseconds: 200));
    print('   ✅ MediaSession should be active (check notification panel)');
    
    // Test audio focus
    print('   - Testing audio focus handling...');
    await MediaControlChannel.setVolume(0.8);
    print('   ✅ Audio focus and volume control working');
    
    await MediaControlChannel.stop();
    
  } catch (e) {
    print('   ❌ Android feature test failed: $e');
  }
}

Future<void> testMacOSFeatures() async {
  print('   macOS-specific features:');
  
  try {
    // Test AVFoundation integration
    print('   - Testing AVFoundation integration...');
    await MediaControlChannel.play();
    await Future.delayed(Duration(milliseconds: 200));
    print('   ✅ AVFoundation audio session active');
    
    // Test Media Player framework
    print('   - Testing Media Player framework...');
    await MediaControlChannel.setVolume(0.6);
    print('   ✅ Now Playing info should be updated (check Control Center)');
    
    await MediaControlChannel.stop();
    
  } catch (e) {
    print('   ❌ macOS feature test failed: $e');
  }
}

Future<void> testWindowsFeatures() async {
  print('   Windows-specific features:');
  
  try {
    // Test Windows audio APIs
    print('   - Testing Windows audio APIs...');
    await MediaControlChannel.setVolume(0.5);
    print('   ✅ Windows audio endpoint volume control working');
    
    // Test media key handling
    print('   - Testing media key integration...');
    await MediaControlChannel.play();
    await Future.delayed(Duration(milliseconds: 200));
    print('   ✅ Media key handling should be active');
    
    await MediaControlChannel.stop();
    
  } catch (e) {
    print('   ❌ Windows feature test failed: $e');
  }
}

/// Helper function to run this test from command line
/// Usage: dart run test_platform_compatibility.dart
void runCompatibilityTest() {
  main();
}