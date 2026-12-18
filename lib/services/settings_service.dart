import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/api_result.dart';
import '../models/provider.dart';
import '../models/request_params.dart';

/// 应用外观与连接设置（不依赖 Flutter 层，便于单元测试）。
class AppSettings {
  ProviderConfig provider = ProviderConfig();

  /// 0 = 跟随系统，1 = 浅色，2 = 深色。
  int themeModeIndex = 0;

  /// 主题种子色索引（对应 AppTheme.seedColors）。
  int seedColorIndex = 0;

  /// 是否启用自定义背景图。
  bool backgroundEnabled = false;

  /// 背景图在应用私有目录中的绝对路径。
  String backgroundPath = '';

  /// 背景高斯模糊强度（sigma）。
  double blurSigma = 12.0;

  /// 背景上的遮罩不透明度（0–0.9）。
  double overlayOpacity = 0.38;

  /// 编辑请求格式：false = multipart/form-data（默认），true = application/json。
  bool useJsonEdits = false;

  Map<String, dynamic> toMap() => <String, dynamic>{
    'provider': provider.toMap(),
    'themeModeIndex': themeModeIndex,
    'seedColorIndex': seedColorIndex,
    'backgroundEnabled': backgroundEnabled,
    'backgroundPath': backgroundPath,
    'blurSigma': blurSigma,
    'overlayOpacity': overlayOpacity,
    'useJsonEdits': useJsonEdits,
  };

  void applyMap(Map<String, dynamic> m) {
    final dynamic pm = m['provider'];
    if (pm is Map) {
      provider.applyMap(Map<String, dynamic>.from(pm));
    }
    themeModeIndex = (m['themeModeIndex'] as num?)?.toInt() ?? 0;
    seedColorIndex = (m['seedColorIndex'] as num?)?.toInt() ?? 0;
    backgroundEnabled = (m['backgroundEnabled'] as bool?) ?? false;
    backgroundPath = (m['backgroundPath'] as String?) ?? '';
    blurSigma = (m['blurSigma'] as num?)?.toDouble() ?? 12.0;
    overlayOpacity = (m['overlayOpacity'] as num?)?.toDouble() ?? 0.38;
    useJsonEdits = (m['useJsonEdits'] as bool?) ?? false;
  }
}

/// 一次读取/写入的完整持久化状态。
class PersistedState {
  PersistedState({
    required this.settings,
    required this.genParams,
    required this.editParams,
    required this.gallery,
  });

  final AppSettings settings;
  final RequestParams genParams;
  final RequestParams editParams;
  final List<GalleryEntry> gallery;

  Map<String, dynamic> toMap() => <String, dynamic>{
    'settings': settings.toMap(),
    'genParams': genParams.toMap(),
    'editParams': editParams.toMap(),
    'gallery': gallery
        .map((GalleryEntry e) => e.toMap())
        .toList(growable: false),
  };
}

class SettingsService {
  SettingsService._();

  static const String _key = 'gpt_image_studio_state_v1';

  static Future<PersistedState> load() async {
    final SharedPreferences sp = await SharedPreferences.getInstance();
    final AppSettings settings = AppSettings();
    final RequestParams gen = RequestParams();
    final RequestParams edit = RequestParams();
    final List<GalleryEntry> gallery = <GalleryEntry>[];

    final String? raw = sp.getString(_key);
    if (raw != null && raw.isNotEmpty) {
      try {
        final dynamic decoded = jsonDecode(raw);
        if (decoded is Map) {
          final Map<String, dynamic> m = Map<String, dynamic>.from(decoded);
          final dynamic s = m['settings'];
          if (s is Map) settings.applyMap(Map<String, dynamic>.from(s));
          final dynamic g = m['genParams'];
          if (g is Map) gen.applyMap(Map<String, dynamic>.from(g));
          final dynamic e = m['editParams'];
          if (e is Map) edit.applyMap(Map<String, dynamic>.from(e));
          final dynamic gl = m['gallery'];
          if (gl is List) {
            for (final dynamic item in gl) {
              if (item is Map) {
                gallery.add(
                  GalleryEntry.fromMap(Map<String, dynamic>.from(item)),
                );
              }
            }
          }
        }
      } catch (_) {
        // 状态损坏时回退到默认值，不影响启动。
      }
    }
    return PersistedState(
      settings: settings,
      genParams: gen,
      editParams: edit,
      gallery: gallery,
    );
  }

  static Future<void> save(PersistedState state) async {
    final SharedPreferences sp = await SharedPreferences.getInstance();
    await sp.setString(_key, jsonEncode(state.toMap()));
  }
}
