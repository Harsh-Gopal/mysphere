# 🖥️ Create Desktop App - Step by Step

## Issue: Missing apps/desktop folder

You need to create the desktop app and enable macOS support. Run these commands:

### Step 1: Navigate to Project Root
```bash
cd "/Users/harshgopal/code/Projects/mysphere"
```

### Step 2: Create Desktop App
```bash
# Create desktop app
flutter create apps/desktop --platforms=macos,windows

# Navigate to desktop app
cd apps/desktop

# Enable macOS support (if not already enabled)
flutter config --enable-macos-desktop
flutter create --platforms=macos .

# Enable Windows support (for future)
flutter config --enable-windows-desktop
flutter create --platforms=windows .
```

### Step 3: Update Desktop App Dependencies
Replace `apps/desktop/pubspec.yaml` with:

```yaml
name: desktop
description: Cross-device sync desktop app (macOS/Windows)
version: 1.0.0+1

environment:
  sdk: '>=3.0.0 <4.0.0'
  flutter: ">=3.10.0"

dependencies:
  flutter:
    sdk: flutter
  
  # Local packages
  core:
    path: ../../packages/core
  clipboard_sync:
    path: ../../packages/clipboard_sync
  media_control:
    path: ../../packages/media_control
  
  # State management
  flutter_riverpod: ^2.4.9
  
  # UI
  cupertino_icons: ^1.0.2

dev_dependencies:
  flutter_test:
    sdk: flutter
  very_good_analysis: ^5.1.0

flutter:
  uses-material-design: true
```

### Step 4: Update Desktop App Main File
Replace `apps/desktop/lib/main.dart` with the complete desktop app code.

### Step 5: Test Desktop App
```bash
# From apps/desktop directory
flutter run -d macos
```

## Quick Fix Commands

Run these in order:

```bash
# 1. Go to project root
cd "/Users/harshgopal/code/Projects/mysphere"

# 2. Create desktop app
flutter create apps/desktop --platforms=macos,windows

# 3. Update dependencies
cd apps/desktop && flutter pub get

# 4. Test run
flutter run -d macos
```