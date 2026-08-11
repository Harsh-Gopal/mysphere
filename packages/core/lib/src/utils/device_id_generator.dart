import 'dart:math';

/// Generates unique device IDs
class DeviceIdGenerator {
  static const String _chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
  static final Random _random = Random();

  /// Generate a unique device ID
  static String generate({int length = 16}) {
    return List.generate(
      length,
      (index) => _chars[_random.nextInt(_chars.length)],
    ).join();
  }

  /// Generate a UUID-like ID
  static String generateUuid() {
    final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
    final randomPart = generate(length: 8);
    return '$timestamp-$randomPart';
  }
}