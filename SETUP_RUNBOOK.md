# 🚀 Cross-Device Sync - Setup Runbook

This is your complete step-by-step guide to get the Flutter monorepo running on **macOS, Windows, and Android** (no iOS).

## 📋 Prerequisites Check

First, let's verify what you have installed and install missing dependencies.

### Step 1: Check Current Installation Status

```bash
# Check Flutter
flutter --version

# Check Dart
dart --version

# Check Xcode
xcode-select --version

# Check Homebrew
brew --version

# Check if melos is installed
melos --version
```

## 🛠️ Install Required Dependencies

### Step 2: Install Homebrew (if not installed)

```bash
# Install Homebrew
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# Add to PATH (follow the instructions shown after installation)
echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zshrc
source ~/.zshrc
```

### Step 3: Install Flutter SDK

```bash
# Install Flutter via Homebrew (recommended for macOS)
brew install --cask flutter

# Or download manually if you prefer:
# cd ~/development
# git clone https://github.com/flutter/flutter.git -b stable
# export PATH="$PATH:`pwd`/flutter/bin"
```

### Step 4: Install macOS Development Tools

```bash
# Install Xcode Command Line Tools (required for macOS development)
sudo xcode-select --install

# Note: Full Xcode is NOT required since we're skipping iOS
# Command Line Tools are sufficient for macOS desktop development
```

### Step 5: Install Android Studio (Required for Android support)

```bash
# Install Android Studio
brew install --cask android-studio

# After installation, open Android Studio and:
# 1. Complete the setup wizard
# 2. Install Android SDK (API 33+ recommended)
# 3. Install Android SDK Build-Tools
# 4. Create an Android Virtual Device (AVD)
# 5. Accept Android licenses

# Alternative: Install Android SDK via command line
# flutter doctor will guide you through this
```

### Step 6: Install Additional Tools

```bash
# Install required build tools
brew install cmake ninja

# Install Git (if not already installed)
brew install git

# Install VS Code (recommended IDE)
brew install --cask visual-studio-code
```

### Step 7: Verify Flutter Installation

```bash
# Run Flutter doctor to check setup
flutter doctor

# Expected output should show:
# ✓ Flutter (Channel stable)
# ✓ macOS toolchain - develop for macOS desktop apps
# ✓ Android toolchain - develop for Android devices
# ✓ VS Code (if installed)

# Fix any issues shown by flutter doctor
flutter doctor --android-licenses  # Accept Android licenses
```

## 📦 Setup Monorepo

### Step 8: Install Melos

```bash
# Activate melos globally
dart pub global activate melos

# Verify installation
melos --version

# Add pub cache to PATH if not already (add to ~/.zshrc)
echo 'export PATH="$PATH":"$HOME/.pub-cache/bin"' >> ~/.zshrc
source ~/.zshrc
```

### Step 9: Bootstrap the Project

```bash
# Navigate to your project directory
cd /path/to/your/cross_device_sync

# Bootstrap all packages (this installs dependencies for all packages)
melos bootstrap

# This command will:
# - Run pub get for all packages
# - Link local package dependencies
# - Set up the workspace
```

### Step 10: Generate Code (Freezed, JSON Serializable)

```bash
# Generate code for all packages that need it
melos run build_runner

# If the above doesn't work, run build_runner manually for each package:
cd packages/core && flutter packages pub run build_runner build --delete-conflicting-outputs
cd ../clipboard_sync && flutter packages pub run build_runner build --delete-conflicting-outputs
cd ../media_control && flutter packages pub run build_runner build --delete-conflicting-outputs
cd ../..
```

## 🧪 Run Tests

### Step 11: Run All Tests

```bash
# Run tests for all packages
melos run test

# Run tests with coverage
melos run test --coverage

# Run tests for specific package
cd packages/clipboard_sync
flutter test
cd ../..
```

### Step 12: Run Static Analysis

```bash
# Run analysis on all packages
melos run analyze

# Format code
melos run format
```

## 📱 Run Applications

### Step 13: Setup Android Emulator

```bash
# List available Android devices
flutter devices

# Create Android emulator (if not done in Android Studio)
# Open Android Studio > AVD Manager > Create Virtual Device

# Start Android emulator
# Option 1: From Android Studio AVD Manager
# Option 2: Command line (replace with your AVD name)
emulator -avd Pixel_7_API_33
```

### Step 14: Run Mobile App (Android)

```bash
# Navigate to mobile app
cd apps/mobile

# Run on Android emulator
flutter run -d android

# Or specify a specific device
flutter run -d emulator-5554

# Run with verbose logging
flutter run -d android --verbose

# Run in debug mode with hot reload enabled (default)
flutter run -d android --debug
```

### Step 15: Run Desktop App (macOS)

```bash
# Navigate to desktop app
cd apps/desktop

# Run on macOS
flutter run -d macos

# Run with verbose logging
flutter run -d macos --verbose

# Run in release mode (faster performance)
flutter run -d macos --release
```

### Step 16: Run Both Apps Simultaneously

```bash
# Terminal 1: Run mobile app (Android)
cd apps/mobile && flutter run -d android

# Terminal 2: Run desktop app (macOS) - open new terminal
cd apps/desktop && flutter run -d macos

# Terminal 3: (Future) Run desktop app (Windows) - when on Windows
cd apps/desktop && flutter run -d windows
```

## 🐛 Development & Debugging

### Step 17: Hot Reload & Development

```bash
# While apps are running, use these commands in the terminal:
# r - Hot reload
# R - Hot restart
# q - Quit
# h - Help

# Enable hot reload logging
flutter run -d android --verbose
flutter run -d macos --verbose
```

### Step 18: Debug Platform Channels

Since your platform channels aren't implemented yet, you can mock them:

```bash
# Run with mock platform channels (add this to your main.dart temporarily)
# This prevents platform channel errors during development
```

Add this to your `main.dart` files for testing:

```dart
import 'package:flutter/services.dart';

void main() {
  // Mock platform channels for development
  _setupMockChannels();
  
  runApp(
    const ProviderScope(
      child: CrossDeviceSyncMobileApp(),
    ),
  );
}

void _setupMockChannels() {
  // Mock clipboard channel
  const MethodChannel('clipboard_sync')
      .setMockMethodCallHandler((MethodCall methodCall) async {
    switch (methodCall.method) {
      case 'getClipboard':
        return 'Mock clipboard content';
      case 'setClipboard':
        return true;
      case 'startMonitoring':
        return true;
      case 'stopMonitoring':
        return true;
      default:
        throw PlatformException(code: 'UNIMPLEMENTED');
    }
  });

  // Mock media control channel
  const MethodChannel('media_control')
      .setMockMethodCallHandler((MethodCall methodCall) async {
    switch (methodCall.method) {
      case 'play':
      case 'pause':
      case 'nextTrack':
      case 'previousTrack':
        return true;
      case 'setVolume':
        return true;
      case 'getMediaInfo':
        return {
          'title': 'Mock Song',
          'artist': 'Mock Artist',
          'isPlaying': false,
          'volume': 0.5,
        };
      default:
        throw PlatformException(code: 'UNIMPLEMENTED');
    }
  });
}
```

### Step 19: Environment Variables & Configuration

```bash
# Create environment configuration (if needed)
export FLUTTER_ENV=development
export LOG_LEVEL=debug

# Add to ~/.zshrc for persistence
echo 'export FLUTTER_ENV=development' >> ~/.zshrc
echo 'export LOG_LEVEL=debug' >> ~/.zshrc
```

## 🔧 Troubleshooting

### Common macOS Flutter Issues

#### Issue 1: Android SDK Issues

```bash
# Accept Android licenses
flutter doctor --android-licenses

# Update Android SDK
# Open Android Studio > SDK Manager > Update components

# Set ANDROID_HOME environment variable (if needed)
export ANDROID_HOME=$HOME/Library/Android/sdk
export PATH=$PATH:$ANDROID_HOME/tools:$ANDROID_HOME/platform-tools
```

#### Issue 2: Android Build Issues

```bash
# Clean Android build
cd apps/mobile
flutter clean
flutter pub get

# Rebuild Android
flutter build apk --debug
```

#### Issue 3: Android Emulator Issues

```bash
# List available devices
flutter devices

# Check Android emulator status
adb devices

# Restart ADB if needed
adb kill-server
adb start-server

# Create new AVD if needed (via Android Studio AVD Manager)
```

#### Issue 4: Melos Command Not Found

```bash
# Ensure pub cache is in PATH
echo $PATH | grep pub-cache

# If not found, add to PATH
export PATH="$PATH":"$HOME/.pub-cache/bin"
echo 'export PATH="$PATH":"$HOME/.pub-cache/bin"' >> ~/.zshrc
```

#### Issue 5: Build Runner Issues

```bash
# Clean and regenerate
cd packages/core
flutter clean
flutter pub get
flutter packages pub run build_runner clean
flutter packages pub run build_runner build --delete-conflicting-outputs
```

## 🎯 Quick Start Commands (Copy-Paste Ready)

Once everything is installed, use these commands for daily development:

```bash
# 1. Bootstrap project (run once or when dependencies change)
melos bootstrap

# 2. Generate code (run when you modify Freezed models)
melos run build_runner

# 3. Run tests
melos run test

# 4. Start Android app (Terminal 1)
cd apps/mobile && flutter run -d android

# 5. Start macOS app (Terminal 2)
cd apps/desktop && flutter run -d macos

# 6. Format code
melos run format

# 7. Analyze code
melos run analyze
```

## 📊 Verification Checklist

- [ ] Flutter doctor shows no issues (macOS ✓, Android ✓)
- [ ] Melos bootstrap completes successfully
- [ ] All tests pass (`melos run test`)
- [ ] Android emulator launches mobile app
- [ ] macOS desktop app launches
- [ ] Both ClipboardSyncWidget and MediaControlWidget display
- [ ] Hot reload works in both apps
- [ ] No platform channel errors (with mocks)
- [ ] Ready for Windows development (when needed)

## 🚀 Next Steps

1. **Implement Platform Channels**: Add native Android/macOS/Windows implementations
2. **Windows Development**: Set up Windows development environment
3. **Network Implementation**: Add WebSocket and Firebase connectivity
4. **Testing**: Add integration tests and platform-specific tests
5. **Production Builds**: Create release builds for all platforms

## 📞 Support

If you encounter issues:

1. Check `flutter doctor` output
2. Verify all dependencies are installed
3. Check the troubleshooting section above
4. Ensure you're using the correct Flutter and Dart versions
5. Try cleaning and rebuilding (`flutter clean && flutter pub get`)

Your monorepo is well-structured with clean architecture. The main challenge will be implementing the platform channels for native functionality, but the UI and business logic are ready to go!