import 'dart:convert';
import 'dart:typed_data';

/// 一次请求返回的单张结果图。
class GeneratedImage {
  GeneratedImage({
    required this.bytes,
    required this.format,
    this.revisedPrompt,
  });

  final Uint8List bytes;

  /// png / webp / jpeg / gif / svg
  final String format;
  final String? revisedPrompt;

  bool get isVector => format == 'svg';

  String get extension => format == 'jpeg' ? 'jpg' : format;

  /// SVG 的 b64_json 解码后是 UTF-8 编码的 XML 文本。
  String? get svgText =>
      isVector ? utf8.decode(bytes, allowMalformed: true) : null;
}

/// 一次 API 调用的完整结果。
class ApiResult {
  ApiResult({required this.images, required this.raw, required this.created});

  final List<GeneratedImage> images;
  final Map<String, dynamic> raw;
  final int created;

  String? get usageSummary {
    final dynamic u = raw['usage'];
    if (u is Map && u['total_tokens'] != null) {
      final int total = (u['total_tokens'] as num).toInt();
      return '本次消耗 $total tokens';
    }
    return null;
  }
}

/// 画廊中的一条历史记录（可持久化）。
class GalleryEntry {
  GalleryEntry({
    required this.id,
    required this.filePath,
    required this.format,
    required this.prompt,
    required this.model,
    required this.createdAt,
    required this.isEdit,
  });

  final String id;
  final String filePath;
  final String format;
  final String prompt;
  final String model;
  final int createdAt;
  final bool isEdit;

  bool get isVector => format == 'svg';

  Map<String, dynamic> toMap() => <String, dynamic>{
    'id': id,
    'filePath': filePath,
    'format': format,
    'prompt': prompt,
    'model': model,
    'createdAt': createdAt,
    'isEdit': isEdit,
  };

  static GalleryEntry fromMap(Map<String, dynamic> m) => GalleryEntry(
    id: (m['id'] as String?) ?? '',
    filePath: (m['filePath'] as String?) ?? '',
    format: (m['format'] as String?) ?? 'png',
    prompt: (m['prompt'] as String?) ?? '',
    model: (m['model'] as String?) ?? '',
    createdAt: (m['createdAt'] as num?)?.toInt() ?? 0,
    isEdit: (m['isEdit'] as bool?) ?? false,
  );
}
