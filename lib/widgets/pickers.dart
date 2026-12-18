import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

import '../models/constants.dart';
import '../models/request_params.dart';

/// 从系统相册选择图片，统一转成 [PickedImage]（含真实 MIME）。
class Pickers {
  Pickers._();

  static final ImagePicker _picker = ImagePicker();

  static Future<PickedImage?> single() async {
    final XFile? file = await _picker.pickImage(source: ImageSource.gallery);
    if (file == null) return null;
    return _toPicked(file);
  }

  /// 官方编辑端点最多 16 张输入图。
  static Future<List<PickedImage>> multi() async {
    final List<XFile> files = await _picker.pickMultiImage(
      limit: ApiConstants.maxEditImages,
    );
    final List<PickedImage> result = <PickedImage>[];
    for (final XFile file in files) {
      result.add(await _toPicked(file));
    }
    return result;
  }

  static Future<PickedImage> _toPicked(XFile file) async {
    final Uint8List bytes = await file.readAsBytes();
    final PickedImage image = PickedImage(name: file.name, bytes: bytes);
    // 相册临时文件常无扩展名，按真实 MIME 补齐文件名。
    final String ext = _extFor(image.mimeType);
    final String name = file.name.toLowerCase().endsWith('.$ext')
        ? file.name
        : '${file.name}.$ext';
    return PickedImage(name: name, bytes: bytes, mimeType: image.mimeType);
  }

  static String _extFor(String mime) {
    switch (mime) {
      case 'image/jpeg':
        return 'jpg';
      case 'image/webp':
        return 'webp';
      case 'image/gif':
        return 'gif';
      case 'image/bmp':
        return 'bmp';
      default:
        return 'png';
    }
  }
}
