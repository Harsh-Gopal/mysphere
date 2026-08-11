# 🔧 Complete Fix Guide - All Issues

## Current Issues:
1. ❌ Melos not working (directory path with spaces)
2. ❌ No Android devices detected 
3. ❌ Navigation errors (wrong directory)

## 🚀 Step-by-Step Solution

### Step 1: Navigate to Correct Directory
```bash
# First, find where you are
pwd

# Navigate back to project root (adjust path as needed)
cd "/Users/harshgopal/code/Projects/Kiro projects/mysphere"

# Or if you moved it:
cd "/Users/harshgopal/code/Projects/mysphere"

# Verify you're in the right place
ls -la
# Should see: apps/ packages/ melos.yaml README.md
```

### Step 2: Fix Android Device Detection

#### Option A: Create Android Emulator (Recommended)
```bash
# 1. Open Android Studio
open -a "Android Studio"

# 2. In Android Studio:
# - Go to Tools > AVD Manager
# - Click "Create Virtual Device"
# - Choose "Phone" > "Pixel 7" > Next
# - Choose "API 33" (Android 13) > Next  
# - Click "Finish"
# - Click the "Play" button to start emulator

# 3. Verify emulator is running
flutter devices
# Should show: Android SDK built for arm64 • emulator-5554
```

#### Option B: Connect Physical Android Device
```bash
# 1. Enable Developer Options on your Android device:
# - Settings > About Phone > Tap "Build Number" 7 times
# - Settings > Developer Options > Enable "USB Debugging"

# 2. Connect via USB cable

# 3. Verify connection
adb devices
flutter devices
```

#### Option C: Use Wireless Debugging (Android 11+)
```bash
# 1. On Android device:
# - Settings > Developer Options > Wireless Debugging > ON
# - Tap "Pair device with pairing code"

# 2. On Mac, pair device:
adb pair <IP_ADDRESS>:<PORT>
# Enter pairing code from device

# 3. Connect:
adb connect <IP_ADDRESS>:<PORT>

# 4. Verify:
flutter devices
```

### Step 3: Fix Melos (Optional - Project Works Without It)

#### Option A: Move Project to Path Without Spaces
```bash
# Move project to avoid space issues
sudo mv "/Users/harshgopal/code/Projects/Kiro projects/mysphere" "/Users/harshgopal/code/Projects/mysphere"

# Navigate to new location
cd "/Users/harshgopal/code/Projects/mysphere"

# Now melos should work
melos bootstrap
```

#### Option B: Continue Without Melos (Easier)
```bash
# Melos is optional - you can run everything manually
# All dependencies are already installed
```

### Step 4: Run Your Apps

#### Terminal 1: Android App
```bash
# Make sure you're in project root
cd "/Users/harshgopal/code/Projects/Kiro projects/mysphere"
# OR
cd "/Users/harshgopal/code/Projects/mysphere"

# Navigate to mobile app
cd apps/mobile

# Check available devices
flutter devices

# Run on Android (replace with your device ID)
flutter run -d emulator-5554
# OR
flutter run -d android  # if only one Android device
```

#### Terminal 2: macOS App
```bash
# Open NEW terminal window
# Navigate to project root
cd "/Users/harshgopal/code/Projects/Kiro projects/mysphere"
# OR  
cd "/Users/harshgopal/code/Projects/mysphere"

# Navigate to desktop app
cd apps/desktop

# Run on macOS
flutter run -d macos
```

## 🛠️ Quick Android Emulator Setup

If you don't have Android Studio, install it first:

```bash
# Install Android Studio
brew install --cask android-studio

# Open Android Studio
open -a "Android Studio"

# Follow setup wizard:
# 1. Install Android SDK
# 2. Accept licenses
# 3. Create AVD (Android Virtual Device)
```

## 🔍 Troubleshooting Commands

### Check Flutter Setup
```bash
flutter doctor
# Fix any issues shown
```

### Check Available Devices
```bash
flutter devices
# Should show macOS and Android devices
```

### Check ADB Connection
```bash
adb devices
# Should show connected Android devices
```

### Restart ADB if Issues
```bash
adb kill-server
adb start-server
```

## 📱 Expected Output

After setup, `flutter devices` should show:
```
Android SDK built for arm64 • emulator-5554 • android-arm64 • Android 13 (API 33)
macOS (desktop) • macos • darwin-arm64 • macOS 15.6.1
```

## 🎯 Quick Test

Once Android emulator is running:

```bash
# Terminal 1: Android
cd apps/mobile && flutter run -d android

# Terminal 2: macOS  
cd apps/desktop && flutter run -d macos
```

Both apps should launch with working UI and mock platform channels!