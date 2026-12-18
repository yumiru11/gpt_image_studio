/// 官方常量表。
///
/// 全部取值依据 OpenAI 官方 API 参考与图像生成指南核实（核验日期 2026-11-07）：
///  - developers.openai.com/api/reference/resources/images/methods/generate
///  - developers.openai.com/api/reference/resources/images/methods/edit
///  - developers.openai.com/api/docs/guides/image-generation
///  - developers.openai.com/api/docs/models
///
/// 仅收录用户要求的 GPT Image 2 / 2.5 / 2.6 系列模型。
library;

/// 单个 GPT Image 模型的能力元数据。
class ImageModelInfo {
  const ImageModelInfo({
    required this.id,
    required this.label,
    required this.series,
    required this.role,
    required this.supportsXhighMax,
    required this.supportsMarkup,
    required this.supportsAdvancedFormats,
    this.isSnapshot = false,
  });

  /// 请求中使用的精确 model ID。
  final String id;

  /// 界面展示名。
  final String label;

  /// 所属系列：'2' / '2.5' / '2.6'。
  final String series;

  /// 官方定位说明。
  final String role;

  /// 是否支持 `xhigh` / `max` 画质（官方：仅 2.5 系列）。
  final bool supportsXhighMax;

  /// 是否支持标记引导编辑 `markup`（官方：2.5 / 2.6 系列）。
  final bool supportsMarkup;

  /// 是否支持 2.6 引入的 `complexity`、原生 SVG / GIF 输出。
  final bool supportsAdvancedFormats;

  /// 是否为带日期的固定快照版本。
  final bool isSnapshot;
}

class ApiConstants {
  ApiConstants._();

  /// 默认模型：GPT Image 2.6 Flare（快速迭代）。
  static const String defaultModel = 'gpt-image-2.6-flare';

  /// GPT Image 2 / 2.5 / 2.6 全系列模型（官方 generate 端点 ImageModel 枚举）。
  static const List<ImageModelInfo> models = <ImageModelInfo>[
    ImageModelInfo(
      id: 'gpt-image-2',
      label: 'GPT Image 2',
      series: '2',
      role: '旗舰画质，灵活尺寸与高保真输入',
      supportsXhighMax: false,
      supportsMarkup: false,
      supportsAdvancedFormats: false,
    ),
    ImageModelInfo(
      id: 'gpt-image-2-2026-04-21',
      label: 'GPT Image 2 · 快照',
      series: '2',
      role: 'GPT Image 2 的 2026-04-21 固定快照',
      supportsXhighMax: false,
      supportsMarkup: false,
      supportsAdvancedFormats: false,
      isSnapshot: true,
    ),
    ImageModelInfo(
      id: 'gpt-image-2.5-sunburst',
      label: 'GPT Image 2.5 Sunburst',
      series: '2.5',
      role: '编辑精度最高的成品级模型',
      supportsXhighMax: true,
      supportsMarkup: true,
      supportsAdvancedFormats: false,
    ),
    ImageModelInfo(
      id: 'gpt-image-2.5-sunburst-2026-09-08',
      label: 'GPT Image 2.5 Sunburst · 快照',
      series: '2.5',
      role: '2.5 Sunburst 的 2026-09-08 固定快照',
      supportsXhighMax: true,
      supportsMarkup: true,
      supportsAdvancedFormats: false,
      isSnapshot: true,
    ),
    ImageModelInfo(
      id: 'gpt-image-2.5-flare',
      label: 'GPT Image 2.5 Flare',
      series: '2.5',
      role: '快速、高质量的日常生图',
      supportsXhighMax: true,
      supportsMarkup: true,
      supportsAdvancedFormats: false,
    ),
    ImageModelInfo(
      id: 'gpt-image-2.5-flare-2026-09-08',
      label: 'GPT Image 2.5 Flare · 快照',
      series: '2.5',
      role: '2.5 Flare 的 2026-09-08 固定快照',
      supportsXhighMax: true,
      supportsMarkup: true,
      supportsAdvancedFormats: false,
      isSnapshot: true,
    ),
    ImageModelInfo(
      id: 'gpt-image-2.6-sunburst',
      label: 'GPT Image 2.6 Sunburst',
      series: '2.6',
      role: '精细视觉制作，支持复杂度 / SVG / GIF',
      supportsXhighMax: false,
      supportsMarkup: true,
      supportsAdvancedFormats: true,
    ),
    ImageModelInfo(
      id: 'gpt-image-2.6-flare',
      label: 'GPT Image 2.6 Flare',
      series: '2.6',
      role: '高频快速迭代，支持复杂度 / SVG / GIF',
      supportsXhighMax: false,
      supportsMarkup: true,
      supportsAdvancedFormats: true,
    ),
  ];

  /// 官方推荐的尺寸，以及自动尺寸。
  static const List<String> sizes = <String>[
    'auto',
    '1024x1024',
    '1536x1024',
    '1024x1536',
  ];

  /// 基础画质（所有 GPT Image 模型）。
  static const List<String> baseQualities = <String>[
    'auto',
    'low',
    'medium',
    'high',
  ];

  /// 2.5 系列额外支持的画质档位。
  static const List<String> extendedQualities = <String>['xhigh', 'max'];

  /// 背景（GPT Image 模型）。
  static const List<String> backgrounds = <String>[
    'auto',
    'opaque',
    'transparent',
  ];

  /// 输出格式。SVG / GIF 为 GPT Image 2.6 新增能力。
  static const List<String> outputFormats = <String>[
    'png',
    'webp',
    'jpeg',
    'gif',
    'svg',
  ];

  /// 内容审核强度。
  static const List<String> moderations = <String>['auto', 'low'];

  /// 2.6 引入的规划复杂度；省略时使用模型默认值（2.6 默认为 high）。
  static const List<String> complexities = <String>['low', 'medium', 'high'];

  /// SVG 编写模型的推理强度。
  static const List<String> reasoningEfforts = <String>[
    'none',
    'minimal',
    'low',
    'medium',
    'high',
    'xhigh',
    'max',
  ];

  /// 遗留参数 response_format（GPT Image 恒返回 b64_json，通常不发送）。
  static const List<String> responseFormats = <String>['url', 'b64_json'];

  /// 遗留参数 style（GPT Image 不支持，通常不发送）。
  static const List<String> styles = <String>['vivid', 'natural'];

  /// input_fidelity：仅旧版模型支持；GPT Image 2 系列请省略。
  static const List<String> inputFidelities = <String>['high', 'low'];

  /// n 取值范围。
  static const int minN = 1;
  static const int maxN = 10;

  /// prompt 最大长度。
  static const int maxPromptLength = 32000;

  /// safety_identifier 最大长度。
  static const int maxSafetyIdentifierLength = 128;

  /// partial_images 取值范围。
  static const int maxPartialImages = 3;

  /// GIF 帧数范围与单帧时长下限。
  static const int minFrameCount = 2;
  static const int maxFrameCount = 16;
  static const int minFrameDurationMs = 20;
  static const int defaultFrameCount = 9;
  static const int defaultFrameDurationMs = 200;

  /// 自定义尺寸的像素与边界约束。
  static const int maxEdge = 3840;
  static const int minPixels = 655360;
  static const int maxPixels = 8294400;

  /// 编辑端点最多可传 16 张输入图。
  static const int maxEditImages = 16;

  /// 按 model ID 查能力信息。
  static ImageModelInfo? modelById(String id) {
    for (final ImageModelInfo m in models) {
      if (m.id == id) return m;
    }
    return null;
  }

  /// 该模型允许的画质档位。
  static List<String> qualitiesFor(String modelId) {
    final ImageModelInfo? info = modelById(modelId);
    if (info != null && info.supportsXhighMax) {
      return <String>[...baseQualities, ...extendedQualities];
    }
    return baseQualities;
  }

  /// 校验自定义 `WIDTHxHEIGHT` 尺寸，返回错误文本或 null。
  /// 规则来自官方 generate/edit 参考页。
  static String? validateCustomSize(String value) {
    final String v = value.trim();
    if (v == 'auto' || sizes.contains(v)) return null;
    final RegExpMatch? m = RegExp(r'^(\d+)x(\d+)$').firstMatch(v);
    if (m == null) return '尺寸格式应为 宽x高（例如 1536x864）';
    final int w = int.parse(m.group(1)!);
    final int h = int.parse(m.group(2)!);
    if (w <= 0 || h <= 0) return '宽高必须为正整数';
    if (w % 16 != 0 || h % 16 != 0) return '宽高必须都能被 16 整除';
    final double ratio = w / h;
    if (ratio < 1 / 3 || ratio > 3) return '宽高比需介于 1:3 与 3:1 之间';
    if (w > maxEdge || h > maxEdge) return '单边最长不能超过 3840 像素';
    final int pixels = w * h;
    if (pixels < minPixels || pixels > maxPixels) {
      return '总像素数需介于 655,360 与 8,294,400 之间';
    }
    return null;
  }
}
