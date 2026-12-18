import 'dart:convert';
import 'dart:typed_data';

import 'constants.dart';

/// 用户选择的一张本地图片（原图 / 遮罩 / 标记层 / 背景）。
class PickedImage {
  PickedImage({required this.name, required this.bytes, String? mimeType})
    : mimeType = mimeType ?? detectMime(bytes, fallback: mimeFromName(name));

  final String name;
  final Uint8List bytes;
  final String mimeType;

  /// 官方 JSON 形式支持 `image_url` 为 base64 data URL。
  String get dataUrl => 'data:$mimeType;base64,${base64Encode(bytes)}';

  /// 官方要求遮罩 PNG 必须包含 alpha 通道。
  /// PNG IHDR 的第 25 字节为 colorType：4 = 灰度+Alpha，6 = RGBA。
  bool get hasAlphaChannel {
    if (mimeType != 'image/png' || bytes.length < 26) return false;
    return bytes[25] == 4 || bytes[25] == 6;
  }

  static String mimeFromName(String name) {
    final String ext = name.split('.').last.toLowerCase();
    switch (ext) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'webp':
        return 'image/webp';
      case 'gif':
        return 'image/gif';
      case 'bmp':
        return 'image/bmp';
      default:
        return 'image/png';
    }
  }

  /// 通过文件头魔数判定真实 MIME，避免相册返回的临时文件名无扩展名。
  static String detectMime(Uint8List b, {required String fallback}) {
    bool has(int i, List<int> sig) {
      if (b.length < i + sig.length) return false;
      for (int j = 0; j < sig.length; j++) {
        if (b[i + j] != sig[j]) return false;
      }
      return true;
    }

    if (has(0, <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])) {
      return 'image/png';
    }
    if (has(0, <int>[0xFF, 0xD8, 0xFF])) return 'image/jpeg';
    if (has(0, <int>[0x47, 0x49, 0x46, 0x38])) return 'image/gif';
    if (has(0, <int>[0x52, 0x49, 0x46, 0x46]) &&
        has(8, <int>[0x57, 0x45, 0x42, 0x50])) {
      return 'image/webp';
    }
    if (has(0, <int>[0x42, 0x4D])) return 'image/bmp';
    return fallback;
  }
}

/// 生成与编辑共用的一套完整请求参数。
///
/// 覆盖官方 `/v1/images/generations` 与 `/v1/images/edits` 的全部请求字段。
/// 生成页与编辑页各持有一个实例，参数面板可复用。
class RequestParams {
  // ---- 基础 ----
  String model = ApiConstants.defaultModel;
  String prompt = '';

  /// 生成数量 1–10。
  int n = 1;

  /// 预设尺寸（auto / 1024x1024 / 1536x1024 / 1024x1536）。
  String size = 'auto';

  /// 是否启用自定义 WIDTHxHEIGHT。
  bool customSize = false;
  String customWidth = '1536';
  String customHeight = '864';

  String quality = 'auto';
  String background = 'auto';
  String outputFormat = 'png';
  String moderation = 'auto';

  // ---- 输出 ----
  /// 0–100，仅 jpeg / webp。
  int outputCompression = 100;

  // ---- 2.6 规划复杂度 ----
  /// null 表示不发送，使用模型默认（2.6 默认 high）。
  String? complexity;

  // ---- GIF ----
  int frameCount = ApiConstants.defaultFrameCount;
  int frameDurationMs = ApiConstants.defaultFrameDurationMs;

  // ---- 流式 ----
  bool stream = false;

  /// 0–3，仅流式响应有意义。
  int partialImages = 0;

  // ---- 安全与兼容 ----
  String safetyIdentifier = '';

  /// 遗留参数，空字符串表示不发送（GPT Image 恒返回 b64_json）。
  String responseFormat = '';

  /// 遗留参数，空字符串表示不发送。
  String style = '';

  /// 已弃用，空字符串表示不发送。
  String user = '';

  // ---- SVG ----
  /// svg.model：SVG 编写模型，需项目权限；空表示不发送。
  String svgModel = '';

  /// svg.reasoning.effort。
  String svgReasoningEffort = '';

  // ---- 编辑专用 ----
  final List<PickedImage> images = <PickedImage>[];
  PickedImage? mask;
  PickedImage? markup;

  /// input_fidelity：仅旧版模型支持，2 系列建议留空。
  String inputFidelity = '';

  String get effectiveSize =>
      customSize ? '${customWidth}x${customHeight}' : size;

  bool get isGif => outputFormat == 'gif';
  bool get isSvg => outputFormat == 'svg';
  bool get needsCompression => outputFormat == 'jpeg' || outputFormat == 'webp';

  /// 构造两个端点共用的标量字段。
  Map<String, dynamic> _commonJson({
    required bool isEdit,
    required bool sendModel,
  }) {
    final Map<String, dynamic> m = <String, dynamic>{
      'prompt': prompt.trim(),
      'n': n,
      'size': effectiveSize,
      'quality': quality,
      'background': background,
      'output_format': outputFormat,
      'moderation': moderation,
    };
    if (sendModel) m['model'] = model;

    if (needsCompression) m['output_compression'] = outputCompression;
    if (complexity != null) m['complexity'] = complexity;

    if (isGif) {
      m['frame_count'] = frameCount;
      m['frame_duration_ms'] = frameDurationMs;
    }

    if (stream) {
      m['stream'] = true;
      if (partialImages > 0) m['partial_images'] = partialImages;
    }

    if (safetyIdentifier.trim().isNotEmpty) {
      m['safety_identifier'] = safetyIdentifier.trim();
    }
    if (responseFormat.isNotEmpty) m['response_format'] = responseFormat;
    if (style.isNotEmpty) m['style'] = style;
    if (user.trim().isNotEmpty) m['user'] = user.trim();

    if (isEdit) {
      if (inputFidelity.isNotEmpty) m['input_fidelity'] = inputFidelity;
    } else if (isSvg) {
      final Map<String, dynamic> svg = <String, dynamic>{};
      if (svgModel.trim().isNotEmpty) svg['model'] = svgModel.trim();
      if (svgReasoningEffort.isNotEmpty) {
        svg['reasoning'] = <String, dynamic>{'effort': svgReasoningEffort};
      }
      if (svg.isNotEmpty) m['svg'] = svg;
    }
    return m;
  }

  /// 生图端点 JSON body。
  Map<String, dynamic> toGenerateJson({bool sendModel = true}) =>
      _commonJson(isEdit: false, sendModel: sendModel);

  /// 编辑端点 JSON body（官方参考页的 application/json 形式）。
  Map<String, dynamic> toEditJson({bool sendModel = true}) {
    final Map<String, dynamic> m = _commonJson(
      isEdit: true,
      sendModel: sendModel,
    );
    m['images'] = images
        .map((PickedImage e) => <String, dynamic>{'image_url': e.dataUrl})
        .toList();
    final PickedImage? mk = markup;
    if (mk != null) {
      m['markup'] = <String, dynamic>{'image_url': mk.dataUrl};
    }
    final PickedImage? msk = mask;
    if (msk != null) {
      m['mask'] = <String, dynamic>{'image_url': msk.dataUrl};
    }
    return m;
  }

  /// 编辑端点 multipart/form-data 的标量字段（文件单独作为 part 上传）。
  /// 覆盖官方 curl 示例中的 `image[]` / `mask` / `markup` 形式。
  Map<String, String> toEditMultipartFields({bool sendModel = true}) {
    final Map<String, dynamic> j = _commonJson(
      isEdit: true,
      sendModel: sendModel,
    );
    final Map<String, String> fields = <String, String>{};
    j.forEach((String k, dynamic v) {
      if (v is Map || v is List) return; // 嵌套对象不走 multipart 字段
      fields[k] = v.toString();
    });
    return fields;
  }

  /// 阻断性校验，返回错误文本或 null。
  String? validate({required bool isEdit}) {
    if (prompt.trim().isEmpty) return '请输入提示词';
    if (prompt.length > ApiConstants.maxPromptLength) {
      return '提示词不能超过 32000 字符';
    }
    if (isEdit && images.isEmpty) return '请至少添加一张原图';
    if (images.length > ApiConstants.maxEditImages) {
      return '编辑端点最多支持 16 张输入图';
    }
    if (mask != null && markup != null) {
      return 'mask（遮罩）与 markup（标记层）不能同时使用';
    }
    final String? sizeError = ApiConstants.validateCustomSize(effectiveSize);
    if (sizeError != null) return sizeError;

    if (background == 'transparent' &&
        outputFormat != 'png' &&
        outputFormat != 'webp') {
      return '透明背景要求输出格式为 png 或 webp';
    }
    if (isGif) {
      if (stream) return 'GIF 输出不支持流式响应';
      if (partialImages > 0) return 'GIF 输出不支持 partial_images';
      if (frameCount < ApiConstants.minFrameCount ||
          frameCount > ApiConstants.maxFrameCount) {
        return 'GIF 帧数需在 2–16 之间';
      }
      if (frameDurationMs < ApiConstants.minFrameDurationMs) {
        return '单帧时长不能小于 20 毫秒';
      }
    }
    if (isSvg) {
      if (n != 1) return 'SVG 输出要求 n = 1';
      if (stream) return 'SVG 输出不支持流式响应';
      if (partialImages > 0) return 'SVG 输出不支持 partial_images';
    }
    if (n < ApiConstants.minN || n > ApiConstants.maxN) {
      return 'n 需在 1–10 之间';
    }
    if (partialImages < 0 || partialImages > ApiConstants.maxPartialImages) {
      return 'partial_images 需在 0–3 之间';
    }
    if (outputCompression < 0 || outputCompression > 100) {
      return 'output_compression 需在 0–100 之间';
    }
    if (safetyIdentifier.length > ApiConstants.maxSafetyIdentifierLength) {
      return 'safety_identifier 不能超过 128 字符';
    }
    return null;
  }

  /// 非阻断提示：模型与参数的能力适配说明。
  List<String> softWarnings({required bool isEdit}) {
    final List<String> w = <String>[];
    final ImageModelInfo? info = ApiConstants.modelById(model);
    if (info != null) {
      if (complexity != null && !info.supportsAdvancedFormats) {
        w.add('当前模型可能忽略规划复杂度');
      }
      if ((isSvg || isGif) && !info.supportsAdvancedFormats) {
        w.add('当前模型可能不支持 SVG / GIF 输出');
      }
      if ((quality == 'xhigh' || quality == 'max') && !info.supportsXhighMax) {
        w.add('当前模型不支持 xhigh / max 画质');
      }
      if (isEdit && markup != null && !info.supportsMarkup) {
        w.add('当前模型不支持标记层');
      }
    }
    if (isEdit && inputFidelity.isNotEmpty) {
      w.add('输入保真度仅适用于旧版模型');
    }
    if (isEdit && isSvg) {
      w.add('编辑端点不支持 SVG 输出，请改用生图');
    }
    if (isEdit && mask != null && mask?.hasAlphaChannel == false) {
      w.add('遮罩缺少 alpha 通道，请使用透明 PNG');
    }
    if (isGif && n > 1) {
      w.add('GIF 受总像素预算限制，请减小帧数或尺寸');
    }
    if (outputFormat == 'svg' && svgModel.trim().isEmpty) {
      w.add('SVG 输出可能需要相应权限');
    }
    return w;
  }

  /// 模型切换后清理不再适用的取值。
  void reconcileWithModel() {
    final List<String> allowed = ApiConstants.qualitiesFor(model);
    if (!allowed.contains(quality)) quality = 'auto';
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
    'model': model,
    'prompt': prompt,
    'n': n,
    'size': size,
    'customSize': customSize,
    'customWidth': customWidth,
    'customHeight': customHeight,
    'quality': quality,
    'background': background,
    'outputFormat': outputFormat,
    'moderation': moderation,
    'outputCompression': outputCompression,
    'complexity': complexity,
    'frameCount': frameCount,
    'frameDurationMs': frameDurationMs,
    'stream': stream,
    'partialImages': partialImages,
    'safetyIdentifier': safetyIdentifier,
    'responseFormat': responseFormat,
    'style': style,
    'user': user,
    'svgModel': svgModel,
    'svgReasoningEffort': svgReasoningEffort,
    'inputFidelity': inputFidelity,
  };

  void applyMap(Map<String, dynamic> m) {
    model = (m['model'] as String?) ?? ApiConstants.defaultModel;
    prompt = (m['prompt'] as String?) ?? '';
    n = (m['n'] as num?)?.toInt() ?? 1;
    size = (m['size'] as String?) ?? 'auto';
    customSize = (m['customSize'] as bool?) ?? false;
    customWidth = (m['customWidth'] as String?) ?? '1536';
    customHeight = (m['customHeight'] as String?) ?? '864';
    quality = (m['quality'] as String?) ?? 'auto';
    background = (m['background'] as String?) ?? 'auto';
    outputFormat = (m['outputFormat'] as String?) ?? 'png';
    moderation = (m['moderation'] as String?) ?? 'auto';
    outputCompression = (m['outputCompression'] as num?)?.toInt() ?? 100;
    complexity = m['complexity'] as String?;
    frameCount =
        (m['frameCount'] as num?)?.toInt() ?? ApiConstants.defaultFrameCount;
    frameDurationMs =
        (m['frameDurationMs'] as num?)?.toInt() ??
        ApiConstants.defaultFrameDurationMs;
    stream = (m['stream'] as bool?) ?? false;
    partialImages = (m['partialImages'] as num?)?.toInt() ?? 0;
    safetyIdentifier = (m['safetyIdentifier'] as String?) ?? '';
    responseFormat = (m['responseFormat'] as String?) ?? '';
    style = (m['style'] as String?) ?? '';
    user = (m['user'] as String?) ?? '';
    svgModel = (m['svgModel'] as String?) ?? '';
    svgReasoningEffort = (m['svgReasoningEffort'] as String?) ?? '';
    inputFidelity = (m['inputFidelity'] as String?) ?? '';
    reconcileWithModel();
  }
}
