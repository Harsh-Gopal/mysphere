import '../entities/clipboard_content.dart';

/// Abstract repository for clipboard operations
/// Follows Clean Architecture - domain layer defines the contract
abstract class ClipboardRepository {
  /// Stream of clipboard changes from all devices
  Stream<ClipboardContent> get clipboardStream;

  /// Get current clipboard content from local device
  Future<ClipboardContent?> getCurrentClipboard();

  /// Set clipboard content on local device
  Future<void> setClipboard(ClipboardContent content);

  /// Sync clipboard content to other devices
  Future<void> syncClipboard(ClipboardContent content);

  /// Get clipboard history (last N items)
  Future<List<ClipboardContent>> getClipboardHistory({int limit = 10});

  /// Clear clipboard history
  Future<void> clearHistory();

  /// Start monitoring clipboard changes
  Future<void> startMonitoring();

  /// Stop monitoring clipboard changes
  Future<void> stopMonitoring();
}