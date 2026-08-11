# 🚀 Quick Commands Reference

## Daily Development Commands

```bash
# 1. Bootstrap (run when dependencies change)
melos bootstrap

# 2. Generate code (run when Freezed models change)
melos run build_runner

# 3. Run tests
melos run test

# 4. Start mobile app (Android)
cd apps/mobile && flutter run -d android

# 5. Start desktop app (macOS) - new terminal
cd apps/desktop && flutter run -d macos

# 6. Format & analyze
melos run format && melos run analyze
```

## Troubleshooting Commands

```bash
# Clean everything
melos clean && melos bootstrap

# Fix Android build issues
cd apps/mobile && flutter clean && flutter pub get

# Regenerate code
cd packages/core && flutter packages pub run build_runner clean
flutter packages pub run build_runner build --delete-conflicting-outputs

# Check Flutter setup
flutter doctor
```

## Device Commands

```bash
# List all Flutter devices
flutter devices

# Start Android emulator (replace with your AVD name)
emulator -avd Pixel_7_API_33

# Check Android devices
adb devices
```

## Hot Reload Commands (while app is running)

- `r` - Hot reload
- `R` - Hot restart  
- `q` - Quit
- `h` - Help