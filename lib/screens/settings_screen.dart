import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../models/provider.dart';
import '../models/request_params.dart';
import '../services/storage_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/controls.dart';
import '../widgets/motion.dart';
import '../widgets/pickers.dart';

/// 设置页：连接、外观、请求偏好与关于。
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Row(
          children: <Widget>[
            Icon(Symbols.settings_rounded, size: 22, color: scheme.primary),
            const SizedBox(width: 10),
            const Text('设置'),
          ],
        ),
      ),
      body: ListView(
        key: const PageStorageKey<String>('settings'),
        padding: const EdgeInsets.only(top: 8, bottom: 32),
        children: const <Widget>[
          FadeSlideIn(child: _ConnectionCard()),
          FadeSlideIn(delay: 70, child: _AppearanceCard()),
          FadeSlideIn(delay: 140, child: _RequestCard()),
          FadeSlideIn(delay: 210, child: _AboutCard()),
        ],
      ),
    );
  }
}

/// 连接与鉴权配置。
class _ConnectionCard extends StatefulWidget {
  const _ConnectionCard();

  @override
  State<_ConnectionCard> createState() => _ConnectionCardState();
}

class _ConnectionCardState extends State<_ConnectionCard> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final ProviderConfig p = state.provider;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool azure = p.kind == ProviderKind.azure;
    final bool custom = p.kind == ProviderKind.custom;

    return AppCard(
      title: '连接与鉴权',
      icon: Symbols.cloud_rounded,
      trailing: Icon(
        p.isConfigured ? Symbols.check_circle_rounded : Symbols.warning_rounded,
        size: 20,
        color: p.isConfigured ? scheme.primary : scheme.error,
      ),
      children: <Widget>[
        ChipChoice(
          label: 'API 提供商',
          icon: Symbols.public_rounded,
          value: p.kind.name,
          options: const <String>['openai', 'azure', 'custom'],
          labels: const <String, String>{
            'openai': 'OpenAI 官方',
            'azure': 'Azure OpenAI',
            'custom': '自定义 / 中转',
          },
          onChanged: (String v) => state.updateProvider((ProviderConfig c) {
            c.kind = ProviderKind.values.firstWhere(
              (ProviderKind k) => k.name == v,
              orElse: () => ProviderKind.openai,
            );
          }),
        ),
        TextInputField(
          label: azure ? 'API Key（api-key 请求头）' : 'API Key（Bearer 鉴权）',
          value: p.apiKey,
          hint: azure ? 'Azure 资源密钥' : 'sk-...',
          icon: Symbols.key_rounded,
          obscureText: _obscure,
          suffix: IconButton(
            tooltip: _obscure ? '显示密钥' : '隐藏密钥',
            icon: Icon(
              _obscure
                  ? Symbols.visibility_rounded
                  : Symbols.visibility_off_rounded,
              size: 18,
            ),
            onPressed: () => setState(() => _obscure = !_obscure),
          ),
          onChanged: (String v) =>
              state.updateProvider((ProviderConfig c) => c.apiKey = v),
        ),
        if (!azure)
          TextInputField(
            label: '组织 ID（可选）',
            value: p.organization,
            hint: 'org-...',
            icon: Symbols.badge_rounded,
            onChanged: (String v) =>
                state.updateProvider((ProviderConfig c) => c.organization = v),
          ),
        if (azure) ...<Widget>[
          TextInputField(
            label: 'Azure 资源名',
            value: p.azureResource,
            hint: '可填资源名或完整域名',
            icon: Symbols.dns_rounded,
            onChanged: (String v) =>
                state.updateProvider((ProviderConfig c) => c.azureResource = v),
          ),
          TextInputField(
            label: '部署名',
            value: p.azureDeployment,
            hint: 'gpt-image-2.6-flare',
            icon: Symbols.hub_rounded,
            onChanged: (String v) => state.updateProvider(
              (ProviderConfig c) => c.azureDeployment = v,
            ),
          ),
          TextInputField(
            label: 'api-version',
            value: p.azureApiVersion,
            hint: '2025-04-01-preview',
            icon: Symbols.api_rounded,
            onChanged: (String v) => state.updateProvider(
              (ProviderConfig c) => c.azureApiVersion = v,
            ),
          ),
        ],
        if (custom) ...<Widget>[
          TextInputField(
            label: 'Base URL',
            value: p.baseUrl,
            hint: 'https://your-endpoint.example.com/v1',
            icon: Symbols.link_rounded,
            onChanged: (String v) =>
                state.updateProvider((ProviderConfig c) => c.baseUrl = v),
          ),
          TextInputField(
            label: '额外请求头名称（可选）',
            value: p.extraHeaderName,
            hint: '例如 X-Custom-Header',
            icon: Symbols.label_rounded,
            onChanged: (String v) => state.updateProvider(
              (ProviderConfig c) => c.extraHeaderName = v,
            ),
          ),
          TextInputField(
            label: '额外请求头值（可选）',
            value: p.extraHeaderValue,
            icon: Symbols.data_object_rounded,
            onChanged: (String v) => state.updateProvider(
              (ProviderConfig c) => c.extraHeaderValue = v,
            ),
          ),
        ],
        const SizedBox(height: 6),
        _EndpointPreview(provider: p),
        if (!p.isConfigured)
          HintBanner(
            text: p.configurationHint,
            icon: Symbols.warning_rounded,
            warning: true,
          ),
      ],
    );
  }
}

class _EndpointPreview extends StatelessWidget {
  const _EndpointPreview({required this.provider});

  final ProviderConfig provider;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Symbols.http_rounded, size: 16, color: scheme.primary),
              const SizedBox(width: 6),
              Text('端点', style: Theme.of(context).textTheme.labelMedium),
            ],
          ),
          const SizedBox(height: 8),
          _EndpointLine(
            label: '生图',
            url: provider.previewEndpoint('images/generations'),
            scheme: scheme,
          ),
          const SizedBox(height: 4),
          _EndpointLine(
            label: '编辑',
            url: provider.previewEndpoint('images/edits'),
            scheme: scheme,
          ),
        ],
      ),
    );
  }
}

class _EndpointLine extends StatelessWidget {
  const _EndpointLine({
    required this.label,
    required this.url,
    required this.scheme,
  });

  final String label;
  final String url;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: 32,
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
        Expanded(
          child: SelectableText(
            url,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontFamily: 'monospace',
              fontSize: 11,
              color: scheme.onSurface,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}

/// 外观：主题、种子色、背景图与高斯模糊。
class _AppearanceCard extends StatelessWidget {
  const _AppearanceCard();

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final int colorIndex = state.settings.seedColorIndex.clamp(
      0,
      AppTheme.seedColors.length - 1,
    );
    final bool hasBackground =
        state.settings.backgroundPath.isNotEmpty &&
        StorageService.backgroundFileExists(state.settings.backgroundPath);

    return AppCard(
      title: '外观',
      icon: Symbols.palette_rounded,
      children: <Widget>[
        ChipChoice(
          label: '主题模式',
          icon: Symbols.brightness_auto_rounded,
          value: '${state.settings.themeModeIndex}',
          options: const <String>['0', '1', '2'],
          labels: const <String, String>{'0': '跟随系统', '1': '浅色', '2': '深色'},
          onChanged: (String v) => state.setThemeModeIndex(int.parse(v)),
        ),
        const SizedBox(height: 10),
        FieldLabel(
          '主题种子色',
          icon: Symbols.format_paint_rounded,
          trailing: AppTheme.seedNames[colorIndex],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: List<Widget>.generate(AppTheme.seedColors.length, (int i) {
            final bool selected = i == colorIndex;
            return Tooltip(
              message: AppTheme.seedNames[i],
              child: InkWell(
                onTap: () => state.setSeedColorIndex(i),
                borderRadius: BorderRadius.circular(22),
                child: AnimatedContainer(
                  duration: Motion.state,
                  curve: Motion.curve,
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppTheme.seedColors[i],
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected ? scheme.onSurface : Colors.transparent,
                      width: selected ? 3 : 1.5,
                    ),
                  ),
                  child: selected
                      ? Center(
                          child: AnimatedContainer(
                            duration: Motion.state,
                            curve: Motion.curve,
                            width: 12,
                            height: 12,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                          ),
                        )
                      : null,
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 12),
        SwitchField(
          label: '自定义背景图',
          subtitle: hasBackground ? '已设置' : '未设置',
          icon: Symbols.wallpaper_rounded,
          value: state.settings.backgroundEnabled,
          onChanged: state.setBackgroundEnabled,
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            FilledButton.tonalIcon(
              onPressed: () => _pickBackground(context, state),
              icon: const Icon(Symbols.add_photo_alternate_rounded),
              label: const Text('选择背景图'),
            ),
            if (state.settings.backgroundPath.isNotEmpty)
              OutlinedButton.icon(
                onPressed: () => state.removeBackground(),
                icon: const Icon(Symbols.delete_rounded),
                label: const Text('移除'),
              ),
          ],
        ),
        SliderField(
          label: '高斯模糊',
          icon: Symbols.blur_on_rounded,
          value: state.settings.blurSigma,
          min: 0,
          max: 30,
          divisions: 30,
          display: state.settings.blurSigma.toStringAsFixed(1),
          enabled: state.settings.backgroundEnabled,
          onChanged: state.setBlurSigma,
        ),
        SliderField(
          label: '遮罩浓度',
          icon: Symbols.opacity_rounded,
          value: state.settings.overlayOpacity,
          min: 0,
          max: 0.9,
          divisions: 18,
          display:
              '${(state.settings.overlayOpacity * 100).toStringAsFixed(0)}%',
          enabled: state.settings.backgroundEnabled,
          onChanged: state.setOverlayOpacity,
        ),
      ],
    );
  }
}

/// 请求偏好与本地记录。
class _RequestCard extends StatelessWidget {
  const _RequestCard();

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final bool json = state.settings.useJsonEdits;

    return AppCard(
      title: '请求偏好',
      icon: Symbols.tune_rounded,
      children: <Widget>[
        SwitchField(
          label: '编辑请求使用 JSON',
          subtitle: json ? 'JSON' : 'Multipart',
          icon: json
              ? Symbols.data_object_rounded
              : Symbols.upload_file_rounded,
          value: json,
          onChanged: state.setUseJsonEdits,
        ),
        FieldLabel(
          '本地画廊',
          icon: Symbols.photo_library_rounded,
          trailing: '${state.gallery.length} / 60 条',
        ),
      ],
    );
  }
}

class _AboutCard extends StatelessWidget {
  const _AboutCard();

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return AppCard(
      title: '关于',
      icon: Symbols.info_rounded,
      dense: true,
      children: <Widget>[
        _AboutLine(label: '应用名称', value: 'GPT Image Studio'),
        _AboutLine(label: '版本', value: '1.0.0+1'),
        _AboutLine(label: '平台', value: 'Android'),
        _AboutLine(label: '包名', value: 'com.m3studio.gpt_image_studio'),
        const SizedBox(height: 8),
        Text(
          '数据仅保存在本机',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _AboutLine extends StatelessWidget {
  const _AboutLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 72,
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
          Expanded(
            child: Text(value, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}

Future<void> _pickBackground(BuildContext context, AppState state) async {
  final PickedImage? image = await Pickers.single();
  if (image == null) return;
  await state.applyBackground(image);
  if (context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('背景图已应用')));
  }
}
