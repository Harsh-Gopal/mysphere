import 'package:freezed_annotation/freezed_annotation.dart';

part 'clipboard_content.freezed.dart';
part 'clipboard_content.g.dart';

/// Represents clipboard content that can be synced across devices
@freezed
class ClipboardContent with _$ClipboardContent {
  const factory ClipboardContent({
    required String id,
    required String deviceId,
    required ClipboardContentType type,
    required String content,
    required DateTime timestamp,
    Map<String, dynamic>? metadata, // For future rich content support
  }) = _ClipboardContent;

  factory ClipboardContent.fromJson(Map<String, dynamic> json) =>
      _$ClipboardContentFromJson(json);
}

/// Types of clipboard content supported
enum ClipboardContentType {
  text('text'),
  image('image'), // Future: base64 encoded images
  file('file');   // Future: file references

  const ClipboardContentType(this.value);
  final String value;

  static ClipboardContentType fromString(String value) {
    return ClipboardContentType.values.firstWhere(
      (type) => type.value == value,
      orElse: () => ClipboardContentType.text,
    );
  }
}