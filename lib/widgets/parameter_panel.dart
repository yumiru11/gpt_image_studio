import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../models/constants.dart';
import '../models/request_params.dart';
import '../state/app_state.dart';
import 'controls.dart';

/// 参数面板：生成页与编辑页共用。
class ParameterPanel extends StatefulWidget {
  const ParameterPanel({
    super.key,
    required this.params,
    required this.isEdit,
    required this.onChanged,
  });

  final RequestParams params;
  final bool isEdit;
  final VoidCallback onChanged;

  @override
  State<ParameterPanel> createState() => _ParameterPanelState();
}

class _ParameterPanelState extends State<ParameterPanel> {
  static const String _omit = '__omit__';

  RequestParams get p => widget.params;

  void _changed() => widget.onChanged();

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final ImageModelInfo? info = ApiConstants.modelById(p.model);
    final List<String> qualities = ApiConstants.qualitiesFor(p.model);
    final List<String> warnings = p.softWarnings(isEdit: widget.isEdit);
    final String? sizeError = p.customSize
        ? ApiConstants.validateCustomSize(p.effectiveSize)
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // ---- 模型 ----
        AppCard(
          title: '模型',
          icon: Symbols.smart_toy_rounded,
          children: <Widget>[
            LabeledDropdown(
              label: '模型 ID',
              icon: Symbols.smart_toy_rounded,
              value: p.model,
              items: ApiConstants.models
                  .map(
                    (ImageModelInfo m) => DropdownMenuItem<String>(
                      value: m.id,
                      child: Text(m.label, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(growable: false),
              onChanged: (String? v) {
                if (v == null) return;
                p.model = v;
                p.reconcileWithModel();
                _changed();
              },
              helper: info?.id,
            ),
            if (info != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: <Widget>[
                    _capabilityChip(
                      context,
                      '${info.series} 系列',
                      Symbols.layers_rounded,
                    ),
                    if (info.supportsXhighMax)
                      _capabilityChip(
                        context,
                        'xhigh / max',
                        Symbols.high_quality_rounded,
                      ),
                    if (info.supportsMarkup)
                      _capabilityChip(context, '标记编辑', Symbols.draw_rounded),
                    if (info.supportsAdvancedFormats)
                      _capabilityChip(
                        context,
                        'SVG / GIF',
                        Symbols.auto_awesome_rounded,
                      ),
                    if (info.isSnapshot)
                      _capabilityChip(context, '固定快照', Symbols.history_rounded),
                  ],
                ),
              ),
          ],
        ),

        // ---- 尺寸与数量 ----
        AppCard(
          title: '尺寸与数量',
          icon: Symbols.aspect_ratio_rounded,
          children: <Widget>[
            ChipChoice(
              label: '输出尺寸',
              icon: Symbols.format_size_rounded,
              value: p.customSize ? 'auto' : p.size,
              options: ApiConstants.sizes,
              labels: const <String, String>{
                'auto': '自动',
                '1024x1024': '方形 1024²',
                '1536x1024': '横向 3:2',
                '1024x1536': '纵向 2:3',
              },
              onChanged: (String v) {
                p.size = v;
                p.customSize = false;
                _changed();
              },
            ),
            SwitchField(
              label: '自定义尺寸',
              subtitle: '16 的倍数 · 1:3–3:1',
              icon: Symbols.straighten_rounded,
              value: p.customSize,
              onChanged: (bool v) {
                p.customSize = v;
                _changed();
              },
            ),
            if (p.customSize) ...<Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextInputField(
                      label: '宽 W',
                      value: p.customWidth,
                      numeric: true,
                      onChanged: (String v) {
                        p.customWidth = v;
                        _changed();
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextInputField(
                      label: '高 H',
                      value: p.customHeight,
                      numeric: true,
                      onChanged: (String v) {
                        p.customHeight = v;
                        _changed();
                      },
                    ),
                  ),
                ],
              ),
              if (sizeError != null)
                HintBanner(
                  text: sizeError,
                  icon: Symbols.warning_rounded,
                  warning: true,
                ),
            ],
            SliderField(
              label: '生成数量',
              icon: Symbols.filter_none_rounded,
              value: p.n.toDouble(),
              min: ApiConstants.minN.toDouble(),
              max: ApiConstants.maxN.toDouble(),
              divisions: ApiConstants.maxN - ApiConstants.minN,
              onChanged: (double v) {
                p.n = v.round();
                _changed();
              },
            ),
          ],
        ),

        // ---- 画质与输出 ----
        AppCard(
          title: '画质与输出',
          icon: Symbols.high_quality_rounded,
          children: <Widget>[
            ChipChoice(
              label: '渲染画质',
              icon: Symbols.gradient_rounded,
              value: p.quality,
              options: qualities,
              onChanged: (String v) {
                p.quality = v;
                _changed();
              },
            ),
            ChipChoice(
              label: '输出格式',
              icon: Symbols.image_rounded,
              value: p.outputFormat,
              options: ApiConstants.outputFormats,
              labels: const <String, String>{
                'png': 'PNG',
                'webp': 'WebP',
                'jpeg': 'JPEG',
                'gif': 'GIF 动图',
                'svg': 'SVG 矢量',
              },
              onChanged: (String v) {
                p.outputFormat = v;
                if (v == 'svg') p.n = 1;
                if (v == 'gif') {
                  p.stream = false;
                  p.partialImages = 0;
                }
                _changed();
              },
            ),
            SegmentedChoice(
              label: '背景',
              icon: Symbols.wallpaper_rounded,
              value: p.background,
              options: ApiConstants.backgrounds,
              onChanged: (String v) {
                p.background = v;
                _changed();
              },
            ),
            SegmentedChoice(
              label: '内容审核',
              icon: Symbols.shield_rounded,
              value: p.moderation,
              options: ApiConstants.moderations,
              onChanged: (String v) {
                p.moderation = v;
                _changed();
              },
            ),
            SliderField(
              label: '压缩率',
              icon: Symbols.speed_rounded,
              value: p.outputCompression.toDouble(),
              min: 0,
              max: 100,
              divisions: 20,
              enabled: p.needsCompression,
              display: p.needsCompression
                  ? '${p.outputCompression}%'
                  : '仅 JPEG / WebP',
              onChanged: (double v) {
                p.outputCompression = v.round();
                _changed();
              },
            ),
          ],
        ),

        // ---- 规划复杂度 ----
        AppCard(
          title: '规划复杂度',
          icon: Symbols.science_rounded,
          children: <Widget>[
            ChipChoice(
              label: '规划投入',
              icon: Symbols.bolt_rounded,
              value: p.complexity ?? _omit,
              options: const <String>[_omit, 'low', 'medium', 'high'],
              labels: const <String, String>{_omit: '模型默认'},
              onChanged: (String v) {
                p.complexity = v == _omit ? null : v;
                _changed();
              },
            ),
          ],
        ),

        // ---- GIF ----
        if (p.isGif)
          AppCard(
            title: '动图 GIF',
            icon: Symbols.gif_box_rounded,
            children: <Widget>[
              SliderField(
                label: '帧数',
                icon: Symbols.filter_none_rounded,
                value: p.frameCount.toDouble().clamp(
                  ApiConstants.minFrameCount.toDouble(),
                  ApiConstants.maxFrameCount.toDouble(),
                ),
                min: ApiConstants.minFrameCount.toDouble(),
                max: ApiConstants.maxFrameCount.toDouble(),
                divisions:
                    ApiConstants.maxFrameCount - ApiConstants.minFrameCount,
                onChanged: (double v) {
                  p.frameCount = v.round();
                  _changed();
                },
              ),
              TextInputField(
                label: '单帧时长（毫秒）',
                icon: Symbols.timer_rounded,
                value: p.frameDurationMs.toString(),
                numeric: true,
                onChanged: (String v) {
                  final int? parsed = int.tryParse(v.trim());
                  if (parsed != null) {
                    p.frameDurationMs = parsed;
                    _changed();
                  }
                },
              ),
            ],
          ),

        // ---- SVG ----
        if (p.isSvg)
          AppCard(
            title: '矢量 SVG',
            icon: Symbols.draw_rounded,
            children: <Widget>[
              TextInputField(
                label: 'SVG 模型',
                icon: Symbols.code_rounded,
                value: p.svgModel,
                onChanged: (String v) {
                  p.svgModel = v;
                  _changed();
                },
              ),
              LabeledDropdown(
                label: '推理强度',
                icon: Symbols.science_rounded,
                value: p.svgReasoningEffort,
                items: <DropdownMenuItem<String>>[
                  const DropdownMenuItem<String>(
                    value: '',
                    child: Text('模型默认'),
                  ),
                  ...LabeledDropdown.fromStrings(ApiConstants.reasoningEfforts),
                ],
                onChanged: (String? v) {
                  p.svgReasoningEffort = v ?? '';
                  _changed();
                },
              ),
            ],
          ),

        // ---- 流式 ----
        AppCard(
          title: '流式响应',
          icon: Symbols.waves_rounded,
          children: <Widget>[
            SwitchField(
              label: '流式生成',
              subtitle: '生成过程预览',
              icon: Symbols.sync_rounded,
              value: p.stream,
              enabled: !p.isGif && !p.isSvg,
              onChanged: (bool v) {
                p.stream = v;
                _changed();
              },
            ),
            SliderField(
              label: '部分图数量',
              icon: Symbols.layers_rounded,
              value: p.partialImages.toDouble(),
              min: 0,
              max: ApiConstants.maxPartialImages.toDouble(),
              divisions: ApiConstants.maxPartialImages,
              enabled: p.stream && !p.isGif && !p.isSvg,
              onChanged: (double v) {
                p.partialImages = v.round();
                _changed();
              },
            ),
          ],
        ),

        // ---- 高级参数 ----
        AppCard(
          title: '高级参数',
          icon: Symbols.shield_rounded,
          dense: true,
          children: <Widget>[
            ExpansionTile(
              title: Text(
                '更多参数',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              leading: Icon(
                Symbols.tune_rounded,
                size: 20,
                color: Theme.of(context).colorScheme.primary,
              ),
              initiallyExpanded: state.showAdvanced,
              onExpansionChanged: state.setAdvanced,
              shape: const Border(),
              collapsedShape: const Border(),
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(top: 8),
              children: <Widget>[
                TextInputField(
                  label: '安全标识',
                  icon: Symbols.verified_rounded,
                  value: p.safetyIdentifier,
                  maxLength: ApiConstants.maxSafetyIdentifierLength,
                  onChanged: (String v) {
                    p.safetyIdentifier = v;
                    _changed();
                  },
                ),
                LabeledDropdown(
                  label: '响应格式',
                  icon: Symbols.data_object_rounded,
                  value: p.responseFormat,
                  items: <DropdownMenuItem<String>>[
                    const DropdownMenuItem<String>(
                      value: '',
                      child: Text('不发送'),
                    ),
                    ...LabeledDropdown.fromStrings(
                      ApiConstants.responseFormats,
                    ),
                  ],
                  onChanged: (String? v) {
                    p.responseFormat = v ?? '';
                    _changed();
                  },
                ),
                LabeledDropdown(
                  label: '风格',
                  icon: Symbols.format_paint_rounded,
                  value: p.style,
                  items: <DropdownMenuItem<String>>[
                    const DropdownMenuItem<String>(
                      value: '',
                      child: Text('不发送'),
                    ),
                    ...LabeledDropdown.fromStrings(ApiConstants.styles),
                  ],
                  onChanged: (String? v) {
                    p.style = v ?? '';
                    _changed();
                  },
                ),
                TextInputField(
                  label: '用户标识',
                  icon: Symbols.text_fields_rounded,
                  value: p.user,
                  onChanged: (String v) {
                    p.user = v;
                    _changed();
                  },
                ),
                if (widget.isEdit)
                  LabeledDropdown(
                    label: '输入保真度',
                    icon: Symbols.photo_camera_rounded,
                    value: p.inputFidelity,
                    items: <DropdownMenuItem<String>>[
                      const DropdownMenuItem<String>(
                        value: '',
                        child: Text('不发送'),
                      ),
                      ...LabeledDropdown.fromStrings(
                        ApiConstants.inputFidelities,
                      ),
                    ],
                    onChanged: (String? v) {
                      p.inputFidelity = v ?? '';
                      _changed();
                    },
                  ),
              ],
            ),
          ],
        ),

        // ---- 能力适配提示 ----
        if (warnings.isNotEmpty)
          AppCard(
            title: '参数适配提示',
            icon: Symbols.info_rounded,
            dense: true,
            children: warnings
                .map(
                  (String w) => HintBanner(
                    text: w,
                    icon: Symbols.warning_rounded,
                    warning: true,
                  ),
                )
                .toList(growable: false),
          ),
      ],
    );
  }

  Widget _capabilityChip(BuildContext context, String text, IconData icon) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Chip(
      avatar: Icon(icon, size: 16, color: scheme.primary),
      label: Text(text, style: Theme.of(context).textTheme.labelSmall),
      backgroundColor: scheme.secondaryContainer.withValues(alpha: 0.6),
      side: BorderSide.none,
      visualDensity: VisualDensity.compact,
    );
  }
}
