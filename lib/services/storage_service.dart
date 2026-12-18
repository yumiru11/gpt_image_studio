import 'dart:io';

import 'package:gal/gal.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/api_result.dart';
import '../models/request_params.dart';

/// 本地文件读写：结果图、背景图、画廊保存。
class StorageService {
  StorageService._();

  static Future<Directory> _outputsDir() async {
    final Directory base = await getApplicationDocumentsDirectory();
    final Directory dir = Directory(p.join(base.path, 'outputs'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static Future<Directory> _appearanceDir() async {
    final Directory base = await getApplicationDocumentsDirectory();
    final Directory dir = Directory(p.join(base.path, 'appearance'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// 将结果图保存到应用私有目录，返回绝对路径。
  static Future<String> saveResult(GeneratedImage image) async {
    final Directory dir = await _outputsDir();
    final String name =
        'gpt_image_${DateTime.now().microsecondsSinceEpoch}.${image.extension}';
    final File file = File(p.join(dir.path, name));
    await file.writeAsBytes(image.bytes, flush: true);
    return file.path;
  }

  /// 保存自定义背景图（复制到私有目录，避免相册临时文件失效）。
  static Future<String> saveBackground(PickedImage image) async {
    final Directory dir = await _appearanceDir();
    for (final FileSystemEntity entity in dir.listSync()) {
      if (entity is File &&
          p.basename(entity.path).startsWith('app_background')) {
        try {
          await entity.delete();
        } catch (_) {
          // 忽略旧文件删除失败。
        }
      }
    }
    String ext = image.mimeType.split('/').last.toLowerCase();
    if (ext == 'jpeg') ext = 'jpg';
    final String path = p.join(dir.path, 'app_background.$ext');
    await File(path).writeAsBytes(image.bytes, flush: true);
    return path;
  }

  /// 清除背景图文件。
  static Future<void> clearBackground() async {
    final Directory dir = await _appearanceDir();
    for (final FileSystemEntity entity in dir.listSync()) {
      if (entity is File &&
          p.basename(entity.path).startsWith('app_background')) {
        try {
          await entity.delete();
        } catch (_) {
          // 忽略。
        }
      }
    }
  }

  static bool backgroundFileExists(String path) {
    if (path.isEmpty) return false;
    return File(path).existsSync();
  }

  /// 保存到系统相册。SVG 为矢量文本，不属于相册媒体，调用方需自行处理。
  static Future<void> saveToGallery(String path) async {
    await Gal.putImage(path);
  }

  static Future<bool> hasGalleryAccess() => Gal.hasAccess();
  static Future<bool> requestGalleryAccess() async {
    final bool granted = await Gal.requestAccess();
    return granted || await Gal.hasAccess();
  }
}
