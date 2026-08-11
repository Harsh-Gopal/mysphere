// Placeholder for clipboard sync functionality
abstract class ClipboardRepository {
  Future<String?> getClipboardContent();
  Future<void> setClipboardContent(String content);
  Stream<String> get clipboardStream;
}