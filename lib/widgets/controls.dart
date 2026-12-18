import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

/// 统一的分组卡片。
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.title,
    required this.icon,
    required this.children,
    this.subtitle,
    this.trailing,
    this.dense = false,
  });

  final String title;
  final IconData icon;
  final String? subtitle;
  final Widget? trailing;
  final List<Widget> children;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final double vertical = dense ? 12 : 16;
    return Card(
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      color: scheme.surfaceContainerLow.withValues(alpha: 0.90),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, vertical, 16, vertical),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(icon, size: 20, color: scheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
            if (subtitle != null) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
            SizedBox(height: dense ? 10 : 16),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// 带标题的下拉选择。
class LabeledDropdown extends StatelessWidget {
  const LabeledDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.helper,
    this.icon,
    this.enabled = true,
  });

  final String label;
  final String value;
  final List<DropdownMenuItem<String>> items;
  final ValueChanged<String?> onChanged;
  final String? helper;
  final IconData? icon;
  final bool enabled;

  static List<DropdownMenuItem<String>> fromStrings(
    List<String> values, {
    Map<String, String>? labels,
  }) {
    return values
        .map(
          (String v) => DropdownMenuItem<String>(
            value: v,
            child: Text(labels?[v] ?? v, overflow: TextOverflow.ellipsis),
          ),
        )
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          FieldLabel(label, icon: icon),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            initialValue: value,
            isExpanded: true,
            items: items,
            onChanged: enabled ? onChanged : null,
            style: Theme.of(context).textTheme.bodyMedium,
            decoration: InputDecoration(
              isDense: true,
              helperText: helper,
              helperMaxLines: 2,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: Theme.of(context).colorScheme.surfaceContainerHighest
                  .withValues(alpha: 0.55),
            ),
          ),
        ],
      ),
    );
  }
}

/// 字段标签。
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.icon, this.trailing});

  final String text;
  final IconData? icon;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Row(
      children: <Widget>[
        if (icon != null) ...<Widget>[
          Icon(icon, size: 16, color: scheme.onSurfaceVariant),
          const SizedBox(width: 6),
        ],
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(color: scheme.onSurface),
          ),
        ),
        if (trailing != null)
          Text(
            trailing!,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: scheme.primary, fontWeight: FontWeight.w600),
          ),
      ],
    );
  }
}

/// 分段按钮（2–4 项）。
class SegmentedChoice extends StatelessWidget {
  const SegmentedChoice({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.icon,
    this.enabled = true,
  });

  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;
  final IconData? icon;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          FieldLabel(label, icon: icon),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SegmentedButton<String>(
              segments: options
                  .map(
                    (String o) => ButtonSegment<String>(
                      value: o,
                      label: Text(_shortLabel(o)),
                    ),
                  )
                  .toList(growable: false),
              selected: <String>{value},
              showSelectedIcon: false,
              onSelectionChanged: enabled
                  ? (Set<String> s) => onChanged(s.first)
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

String _shortLabel(String v) {
  const Map<String, String> zh = <String, String>{
    'auto': '自动',
    'opaque': '不透明',
    'transparent': '透明',
    'low': '低',
    'medium': '中',
    'high': '高',
    'xhigh': '超高',
    'max': '最高',
    'standard': '标准',
    'hd': 'HD',
  };
  return zh[v] ?? v;
}

/// 多选一芯片组（选项较多时使用）。
class ChipChoice extends StatelessWidget {
  const ChipChoice({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.icon,
    this.enabled = true,
    this.labels,
  });

  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;
  final IconData? icon;
  final bool enabled;
  final Map<String, String>? labels;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          FieldLabel(label, icon: icon),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: options
                .map(
                  (String o) => ChoiceChip(
                    label: Text(labels?[o] ?? _shortLabel(o)),
                    selected: value == o,
                    showCheckmark: false,
                    onSelected: enabled
                        ? (bool selected) {
                            if (selected) onChanged(o);
                          }
                        : null,
                  ),
                )
                .toList(growable: false),
          ),
        ],
      ),
    );
  }
}

/// 滑块。
class SliderField extends StatelessWidget {
  const SliderField({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.divisions,
    this.display,
    this.icon,
    this.enabled = true,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final ValueChanged<double> onChanged;
  final String? display;
  final IconData? icon;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          FieldLabel(
            label,
            icon: icon,
            trailing: display ?? value.toStringAsFixed(0),
          ),
          Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divisions,
            label: display ?? value.toStringAsFixed(0),
            onChanged: enabled ? onChanged : null,
          ),
        ],
      ),
    );
  }
}

/// 开关。
class SwitchField extends StatelessWidget {
  const SwitchField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.icon,
    this.enabled = true,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final String? subtitle;
  final IconData? icon;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 20, color: scheme.onSurfaceVariant),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(label, style: Theme.of(context).textTheme.labelLarge),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
              ],
            ),
          ),
          Switch(value: value, onChanged: enabled ? onChanged : null),
        ],
      ),
    );
  }
}

/// 文本输入（内部持有 controller，避免状态刷新时光标跳动）。
class TextInputField extends StatefulWidget {
  const TextInputField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.hint,
    this.icon,
    this.maxLines = 1,
    this.maxLength,
    this.numeric = false,
    this.enabled = true,
    this.obscureText = false,
    this.suffix,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final String? hint;
  final IconData? icon;
  final int maxLines;
  final int? maxLength;
  final bool numeric;
  final bool enabled;
  final bool obscureText;
  final Widget? suffix;

  @override
  State<TextInputField> createState() => _TextInputFieldState();
}

class _TextInputFieldState extends State<TextInputField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
  }

  @override
  void didUpdateWidget(covariant TextInputField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          FieldLabel(widget.label, icon: widget.icon),
          const SizedBox(height: 6),
          TextField(
            controller: _controller,
            enabled: widget.enabled,
            obscureText: widget.obscureText,
            maxLines: widget.maxLines,
            maxLength: widget.maxLength,
            keyboardType: widget.numeric
                ? TextInputType.number
                : TextInputType.text,
            onChanged: widget.onChanged,
            decoration: InputDecoration(
              hintText: widget.hint,
              isDense: true,
              suffixIcon: widget.suffix,
              contentPadding: const EdgeInsets.all(12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: Theme.of(context).colorScheme.surfaceContainerHighest
                  .withValues(alpha: 0.55),
            ),
          ),
        ],
      ),
    );
  }
}

/// 提示条。
class HintBanner extends StatelessWidget {
  const HintBanner({
    super.key,
    required this.text,
    this.icon = Symbols.info_rounded,
    this.warning = false,
  });

  final String text;
  final IconData icon;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Color bg = warning
        ? scheme.errorContainer.withValues(alpha: 0.85)
        : scheme.tertiaryContainer.withValues(alpha: 0.75);
    final Color fg = warning
        ? scheme.onErrorContainer
        : scheme.onTertiaryContainer;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: fg, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
