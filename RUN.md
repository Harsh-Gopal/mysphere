# 🚀 MySphere Media Control - Run Instructions

## Overview

MySphere is a cross-platform media control application built with Flutter that provides real-time audio playback with proper state management. This guide provides comprehensive instructions for running the application on macOS, Windows, and Android platforms.

## 📋 Prerequisites

### Required Software
- **Flutter SDK**: 3.10+ 
- **Dart SDK**: 3.0+
- **Git**: For version control
- **IDE**: VS Code or Android Studio (recommended)

### Platform-Specific Requirements

#### macOS Development
- **Xcode Command Line Tools**: `xcode-select --install`
- **Homebrew**: Package manager for macOS
- **CMake & Ninja**: Build tools (`brew install cmake ninja`)

#### Windows Development  
- **Visual Studio 2022**: With C++ development tools
- **Windows 10 SDK**: Latest version
- **Git for Windows**: Command line tools

#### Android Development
- **Android Studio**: Complete IDE with SDK
- **Android SDK**: API level 33+ recommended
- **Android SDK Build-Tools**: Latest version
- **Java Development Kit (JDK)**: Version 11 or higher

## 🛠️ Initial Setup

### 1. Verify Flutter Installation

```bash
# Check Flutter installation
flutter doctor

# Expected output should show:
# ✓ Flutter (Channel stable, 3.10+)
# ✓ macOS toolchain (for macOS development)
# ✓ Android toolchain (for Android development)
# ✓ Windows toolchain (for Windows development)
```

### 2. Install Dependencies

```bash
# Navigate to project root
cd mysphere

# Install dependencies for all packages
flutter pub get

# For each app directory
cd apps/desktop && flutter pub get
cd ../mobile && flutter pub get
cd ../..

# For each package directory  
cd packages/core && flutter pub get
cd ../media_control && flutter pub get
cd ../clipboard_sync && flutter pub get
cd ../..
```

### 3. Generate Required Code

```bash
# Generate code for packages with build_runner
cd packages/core
dart run build_runner build --delete-conflicting-outputs
cd ../..
```

## 📱 Running Applications

### macOS Desktop Application

#### Quick Start
```bash
# Navigate to desktop app
cd apps/desktop

# Run on macOS
flutter run -d macos
```

#### Advanced Options
```bash
# Run with verbose logging
flutter run -d macos --verbose

# Run in release mode (better performance)
flutter run -d macos --release

# Run with specific device ID
flutter run -d macos --device-id=macos
```

#### Expected Behavior
- App launches within 2-3 seconds
- Media player interface displays immediately (no infinite loading)
- Sample tracks are available for playback
- All media controls (play/pause/stop/next/previous) are functional
- Volume control works with slider and +/- buttons
- Real-time position updates during playback

### Windows Desktop Application

#### Quick Start
```bash
# Navigate to desktop app
cd apps/desktop

# Run on Windows
flutter run -d windows
```

#### Advanced Options
```bash
# Run with verbose logging
flutter run -d windows --verbose

# Run in release mode
flutter run -d windows --release

# Build Windows executable
flutter build windows
```

#### Expected Behavior
- Similar to macOS but with Windows-native window controls
- Media functionality identical to macOS version
- Windows-specific audio session integration

### Android Mobile Application

#### Prerequisites
```bash
# List available Android devices
flutter devices

# Start Android emulator (if not running)
# Option 1: From Android Studio AVD Manager
# Option 2: Command line (replace with your AVD name)
emulator -avd Pixel_7_API_33
```

#### Quick Start
```bash
# Navigate to mobile app
cd apps/mobile

# Run on Android emulator
flutter run -d android
```

#### Advanced Options
```bash
# Run on specific device
flutter run -d emulator-5554

# Run with verbose logging
flutter run -d android --verbose

# Run in release mode
flutter run -d android --release

# Build APK for testing
flutter build apk --debug
```

#### Expected Behavior
- App launches on Android emulator or physical device
- Mobile-optimized UI with touch-friendly controls
- Same media functionality as desktop versions
- Android MediaSession integration for lock screen controls

## 🔧 Development Commands

### Hot Reload (While App is Running)
- `r` - Hot reload (apply code changes instantly)
- `R` - Hot restart (restart app completely)
- `q` - Quit application
- `h` - Show help menu

### Testing
```bash
# Run all tests
cd packages/core && flutter test
cd ../media_control && flutter test

# Run specific test file
flutter test test/use_cases/media_control_use_case_test.dart

# Run tests with coverage
flutter test --coverage
```

### Code Quality
```bash
# Format code
dart format .

# Analyze code for issues
flutter analyze

# Fix common issues automatically
dart fix --apply
```

## 🐛 Troubleshooting Guide

### Common Setup Issues

#### Issue 1: Flutter Doctor Errors

**Problem**: `flutter doctor` shows missing dependencies

**Solution**:
```bash
# Accept Android licenses
flutter doctor --android-licenses

# Install missing components via Android Studio
# Tools > SDK Manager > Install missing components

# Update Flutter
flutter upgrade
```

#### Issue 2: Android Emulator Not Starting

**Problem**: Android emulator fails to launch

**Solutions**:
```bash
# Check available AVDs
emulator -list-avds

# Create new AVD if none exist
# Open Android Studio > AVD Manager > Create Virtual Device

# Start emulator with more RAM
emulator -avd Pixel_7_API_33 -memory 4096

# Check hardware acceleration
emulator -accel-check
```

#### Issue 3: macOS Build Errors

**Problem**: macOS build fails with signing errors

**Solutions**:
```bash
# Clean build directory
flutter clean
flutter pub get

# Disable code signing for debug builds
# In Xcode: Build Settings > Code Signing Identity > Don't Code Sign

# Or run without code signing
flutter run -d macos --debug
```

#### Issue 4: Windows Build Errors

**Problem**: Windows build fails with C++ errors

**Solutions**:
```bash
# Ensure Visual Studio 2022 is installed with C++ tools
# Install Windows 10 SDK

# Clean and rebuild
flutter clean
flutter pub get
flutter run -d windows
```

### Runtime Issues

#### Issue 1: Infinite Loading Spinner

**Problem**: App shows loading spinner indefinitely

**Solution**: This should not occur in the current implementation. If it does:
```bash
# Check console for errors
flutter run -d macos --verbose

# Verify MediaState initialization
# Check MediaRepository implementation
# Ensure LoadingTimeoutHandler is working
```

#### Issue 2: Audio Playback Not Working

**Problem**: Media controls don't respond or audio doesn't play

**Solutions**:
```bash
# Verify just_audio plugin installation
flutter pub deps

# Check platform-specific audio permissions
# Android: RECORD_AUDIO permission in AndroidManifest.xml
# macOS: Microphone usage description in Info.plist

# Test with sample audio files
# Verify assets are properly included in pubspec.yaml
```

#### Issue 3: Platform Channel Errors

**Problem**: Native platform integration fails

**Solutions**:
```bash
# Check platform channel implementation
# Verify native code compilation
# Test with mock implementations first

# For development, use mock platform channels
# See SETUP_RUNBOOK.md for mock channel setup
```

## 📊 Android Emulator Setup

### Creating an Android Virtual Device (AVD)

1. **Open Android Studio**
2. **Navigate to AVD Manager**
   - Tools > AVD Manager
   - Or click AVD Manager icon in toolbar

3. **Create Virtual Device**
   - Click "Create Virtual Device"
   - Select device definition (Pixel 7 recommended)
   - Choose system image (API 33+ recommended)
   - Configure AVD settings:
     - Name: `MySphere_Test_Device`
     - RAM: 4096 MB
     - Internal Storage: 8 GB
     - SD Card: 1 GB (optional)

4. **Launch Emulator**
   - Click play button in AVD Manager
   - Or use command line: `emulator -avd MySphere_Test_Device`

### Emulator Performance Tips

```bash
# Enable hardware acceleration
# Ensure Intel HAXM or AMD Hypervisor is installed

# Start emulator with performance options
emulator -avd MySphere_Test_Device -gpu host -memory 4096 -cores 4

# Use quick boot for faster startup
# AVD Manager > Edit AVD > Advanced Settings > Boot Option: Quick Boot
```

### Connecting Physical Android Device

```bash
# Enable Developer Options on device
# Settings > About Phone > Tap Build Number 7 times

# Enable USB Debugging
# Settings > Developer Options > USB Debugging

# Connect device and verify
adb devices

# Run app on physical device
flutter run -d <device-id>
```

## 🚀 Quick Start Summary

### For Daily Development

```bash
# 1. Start Android emulator (if using emulator)
emulator -avd Pixel_7_API_33

# 2. Run mobile app (Terminal 1)
cd apps/mobile && flutter run -d android

# 3. Run desktop app (Terminal 2)
cd apps/desktop && flutter run -d macos

# 4. Make changes and use hot reload
# Press 'r' in terminal to hot reload changes
```

### For Testing

```bash
# Run all tests
cd packages/core && flutter test
cd ../media_control && flutter test

# Run integration tests
cd apps/desktop && flutter test test/integration_test.dart
cd ../mobile && flutter test test/integration_test.dart
```

### For Building Release Versions

```bash
# Build Android APK
cd apps/mobile && flutter build apk --release

# Build macOS app
cd apps/desktop && flutter build macos --release

# Build Windows executable
cd apps/desktop && flutter build windows --release
```

## 📋 Verification Checklist

Before considering the setup complete, verify:

- [ ] `flutter doctor` shows no critical issues
- [ ] Android emulator launches successfully
- [ ] macOS desktop app launches within 3 seconds
- [ ] Windows desktop app compiles and runs (if on Windows)
- [ ] Media player shows idle state immediately (no infinite loading)
- [ ] Sample audio tracks are visible and playable
- [ ] Play/pause controls work immediately
- [ ] Volume control responds to user input
- [ ] Next/previous track navigation works
- [ ] Real-time position updates during playback
- [ ] Hot reload works in both mobile and desktop apps
- [ ] All unit tests pass
- [ ] Integration tests complete successfully

## 🔗 Additional Resources

- **Flutter Documentation**: https://docs.flutter.dev/
- **just_audio Plugin**: https://pub.dev/packages/just_audio
- **Riverpod State Management**: https://riverpod.dev/
- **Android Development**: https://developer.android.com/studio
- **macOS Development**: https://developer.apple.com/macos/
- **Windows Development**: https://docs.microsoft.com/en-us/windows/apps/

## 📞 Support

If you encounter issues not covered in this guide:

1. Check the troubleshooting section above
2. Verify all prerequisites are installed correctly
3. Run `flutter doctor` and resolve any issues
4. Check the console output for specific error messages
5. Ensure you're using the correct Flutter and Dart versions
6. Try cleaning and rebuilding: `flutter clean && flutter pub get`

The MySphere media control system is designed to provide immediate feedback and eliminate loading states. If you experience any infinite loading or unresponsive behavior, please check the troubleshooting guide or console output for specific error messages.