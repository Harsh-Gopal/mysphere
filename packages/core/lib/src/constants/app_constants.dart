class AppConstants {
  static const String appName = 'MySphere';
  static const String appVersion = '1.0.0';
  
  // Media control constants
  static const double defaultVolume = 0.5;
  static const double volumeStep = 0.1;
  static const Duration seekStep = Duration(seconds: 10);
  
  // Platform channel names
  static const String mediaControlChannel = 'com.mysphere/media_control';
  static const String clipboardSyncChannel = 'com.mysphere/clipboard_sync';
}