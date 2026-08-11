import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';

class VolumeCacheService {
  static const String _volumeKey = 'media_volume';
  static const double _defaultVolume = 0.5;
  
  static VolumeCacheService? _instance;
  SharedPreferences? _prefs;
  
  VolumeCacheService._();
  
  static VolumeCacheService get instance {
    _instance ??= VolumeCacheService._();
    return _instance!;
  }
  
  Future<void> _ensureInitialized() async {
    _prefs ??= await SharedPreferences.getInstance();
  }
  
  /// Get cached volume or return default
  Future<double> getCachedVolume() async {
    try {
      await _ensureInitialized();
      return _prefs?.getDouble(_volumeKey) ?? _defaultVolume;
    } catch (e) {
      print('Error getting cached volume: $e');
      return _defaultVolume;
    }
  }
  
  /// Get cached volume synchronously (returns default if not available)
  double getCachedVolumeSync() {
    try {
      return _prefs?.getDouble(_volumeKey) ?? _defaultVolume;
    } catch (e) {
      print('Error getting cached volume sync: $e');
      return _defaultVolume;
    }
  }
  
  /// Cache volume value
  Future<void> cacheVolume(double volume) async {
    try {
      await _ensureInitialized();
      final clampedVolume = volume.clamp(0.0, 1.0);
      await _prefs?.setDouble(_volumeKey, clampedVolume);
    } catch (e) {
      print('Error caching volume: $e');
    }
  }
  
  /// Initialize the service and return cached volume
  Future<double> initialize() async {
    try {
      await _ensureInitialized();
      return getCachedVolumeSync();
    } catch (e) {
      print('Error initializing volume cache service: $e');
      return _defaultVolume;
    }
  }
}