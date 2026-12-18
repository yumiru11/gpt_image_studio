import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/api_result.dart';
import '../models/constants.dart';
import '../models/provider.dart';
import '../models/request_params.dart';
import '../services/api_service.dart';
import '../services/settings_service.dart';
import '../services/storage_service.dart';

/// 全局应用状态：连接设置、外观、两套请求参数、画廊与运行状态。
class AppState extends ChangeNotifier {
  AppState._(
    this.settings,
    this.genParams,
    this.editParams,
    List<GalleryEntry> gallery,
  ) : gallery = List<GalleryEntry>.from(gallery);

  static Future<AppState> create() async {
    final PersistedState s = await SettingsService.load();
    // 旧版本状态可能含已下架的模型 ID，统一收敛到合法清单。
    for (final RequestParams p in <RequestParams>[s.genParams, s.editParams]) {
      if (ApiConstants.modelById(p.model) == null) {
        p.model = ApiConstants.defaultModel;
      }
      p.reconcileWithModel();
    }
    return AppState._(s.settings, s.genParams, s.editParams, s.gallery);
  }

  final AppSettings settings;
  final RequestParams genParams;
  final RequestParams editParams;
  final List<GalleryEntry> gallery;

  // ---- 运行状态（不持久化）----
  bool busy = false;
  String? errorMessage;
  String? infoMessage;
  ApiResult? lastResult;
  Uint8List? partialPreview;
  int activeTab = 0;
  bool showAdvanced = false;

  ProviderConfig get provider => settings.provider;

  ThemeMode get themeMode {
    switch (settings.themeModeIndex) {
      case 1:
        return ThemeMode.light;
      case 2:
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  RequestParams paramsFor({required bool isEdit}) =>
      isEdit ? editParams : genParams;

  Future<void> persist() async {
    await SettingsService.save(
      PersistedState(
        settings: settings,
        genParams: genParams,
        editParams: editParams,
        gallery: gallery,
      ),
    );
  }

  /// 变更状态并持久化（写入为后台异步，不阻塞 UI）。
  void notify() {
    notifyListeners();
    unawaited(persist());
  }

  void updateProvider(void Function(ProviderConfig p) mutate) {
    mutate(settings.provider);
    notify();
  }

  void setBusy(bool value) {
    busy = value;
    notifyListeners();
  }

  void setPartial(Uint8List? bytes) {
    partialPreview = bytes;
    notifyListeners();
  }

  void setResult(ApiResult? result) {
    lastResult = result;
    notifyListeners();
  }

  void setError(String? message) {
    errorMessage = message;
    notifyListeners();
  }

  void setInfo(String? message) {
    infoMessage = message;
    notifyListeners();
  }

  void setTab(int index) {
    activeTab = index;
    notifyListeners();
  }

  void setAdvanced(bool value) {
    showAdvanced = value;
    notifyListeners();
  }

  void setThemeModeIndex(int index) {
    settings.themeModeIndex = index;
    notify();
  }

  void setSeedColorIndex(int index) {
    settings.seedColorIndex = index;
    notify();
  }

  void setBackgroundEnabled(bool value) {
    settings.backgroundEnabled = value;
    notify();
  }

  void setBlurSigma(double value) {
    settings.blurSigma = value;
    notify();
  }

  void setOverlayOpacity(double value) {
    settings.overlayOpacity = value;
    notify();
  }

  void setUseJsonEdits(bool value) {
    settings.useJsonEdits = value;
    notify();
  }

  /// 从相册选好的字节流设置应用背景。
  Future<void> applyBackground(PickedImage image) async {
    final String path = await StorageService.saveBackground(image);
    settings.backgroundPath = path;
    settings.backgroundEnabled = true;
    notify();
  }

  Future<void> removeBackground() async {
    await StorageService.clearBackground();
    settings.backgroundPath = '';
    settings.backgroundEnabled = false;
    notify();
  }

  void addGallery(List<GalleryEntry> entries) {
    gallery.insertAll(0, entries);
    if (gallery.length > 60) gallery.removeRange(60, gallery.length);
    notify();
  }

  void removeGalleryEntry(GalleryEntry entry) {
    gallery.remove(entry);
    notify();
  }

  void clearGallery() {
    gallery.clear();
    notify();
  }

  /// 发起请求：统一处理校验、错误、结果落盘与画廊记录。
  Future<bool> runRequest({required bool isEdit}) async {
    final RequestParams p = paramsFor(isEdit: isEdit);
    final String? validationError = p.validate(isEdit: isEdit);
    if (validationError != null) {
      setError(validationError);
      return false;
    }
    final String hint = provider.configurationHint;
    if (hint.isNotEmpty) {
      setError(hint);
      return false;
    }
    setError(null);
    setInfo(null);
    setPartial(null);
    setBusy(true);

    final ApiService api = ApiService(
      ProviderConfig()..applyMap(provider.toMap()),
    );
    try {
      final ApiResult result = isEdit
          ? await api.edit(
              p,
              useJson: settings.useJsonEdits,
              onPartial: setPartial,
            )
          : await api.generate(p, onPartial: setPartial);
      setResult(result);
      setPartial(null);

      final List<GalleryEntry> entries = <GalleryEntry>[];
      for (final GeneratedImage img in result.images) {
        final String path = await StorageService.saveResult(img);
        entries.add(
          GalleryEntry(
            id: '${DateTime.now().microsecondsSinceEpoch}_${entries.length}',
            filePath: path,
            format: img.format,
            prompt: p.prompt.trim(),
            model: p.model,
            createdAt: DateTime.now().millisecondsSinceEpoch,
            isEdit: isEdit,
          ),
        );
      }
      addGallery(entries);
      final String? usage = result.usageSummary;
      setInfo(
        '已生成 ${result.images.length} 张${usage == null ? '' : ' · $usage'}',
      );
      return true;
    } on ApiException catch (e) {
      setError(e.friendlyMessage);
      return false;
    } catch (e) {
      setError('生成失败：$e');
      return false;
    } finally {
      api.dispose();
      setBusy(false);
    }
  }
}

/// 向子树提供 [AppState]，并让调用方自动订阅状态变化。
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState notifier, required super.child})
    : super(notifier: notifier);

  static AppState of(BuildContext context) {
    final AppScope? scope = context
        .dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope is missing above this widget');
    return scope!.notifier!;
  }
}
