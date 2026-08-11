# 🚀 Run Project Without Melos

## Issue
Melos is having trouble with the directory path that contains spaces ("Kiro projects"). 

## Solution: Run Manually

Since we already installed all dependencies, you can run the project without melos:

### 1. Generate Code (if needed)
```bash
# Generate code for packages that need it
cd packages/core && dart run build_runner build --delete-conflicting-outputs
cd ../clipboard_sync && dart run build_runner build --delete-conflicting-outputs  
cd ../media_control && dart run build_runner build --delete-conflicting-outputs
cd ../..
```

### 2. Run Tests
```bash
# Test each package individually
cd packages/core && flutter test
cd ../clipboard_sync && flutter test
cd ../media_control && flutter test
cd ../..
```

### 3. Run Apps
```bash
# Terminal 1: Run Android app
cd apps/mobile && flutter run -d android

# Terminal 2: Run macOS app (new terminal)
cd apps/desktop && flutter run -d macos
```

### 4. Development Commands
```bash
# Format code
dart format .

# Analyze code
flutter analyze

# Clean and rebuild if needed
cd apps/mobile && flutter clean && flutter pub get
cd ../desktop && flutter clean && flutter pub get
```

## Alternative: Move Project

If you want melos to work, move the project to a path without spaces:

```bash
# Move to a path without spaces
mv "/Users/harshgopal/code/Projects/Kiro projects/mysphere" "/Users/harshgopal/code/Projects/mysphere"
cd "/Users/harshgopal/code/Projects/mysphere"

# Then melos should work
melos bootstrap
```

## Quick Start (Current Directory)

Since everything is already set up, just run:

```bash
# 1. Start Android app
cd apps/mobile && flutter run -d android

# 2. Start macOS app (new terminal)  
cd apps/desktop && flutter run -d macos
```

Both apps should launch successfully with the mock platform channels working!