import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../state/app_state.dart';
import 'motion.dart';

/// 提交区：一行状态摘要 + 主操作按钮。
class SubmitBar extends StatelessWidget {
  const SubmitBar({super.key, required this.isEdit});

  final bool isEdit;

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final params = state.paramsFor(isEdit: isEdit);
    final bool configured = state.provider.isConfigured;
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SmoothSwitcher(
            child: SizedBox(
              key: ValueKey<String>(
                '${params.model}|${params.outputFormat}|$configured',
              ),
              width: double.infinity,
              child: Row(
                children: <Widget>[
                  Icon(
                    configured
                        ? Symbols.check_circle_rounded
                        : Symbols.warning_rounded,
                    size: 16,
                    color: configured ? scheme.primary : scheme.error,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      configured
                          ? '${params.model} · ${params.outputFormat.toUpperCase()}'
                          : '尚未配置连接',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                  if (!configured)
                    TextButton(
                      onPressed: () => state.setTab(3),
                      child: const Text('去设置'),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              textStyle: Theme.of(context).textTheme.titleMedium,
            ),
            onPressed: state.busy || !configured
                ? null
                : () => state.runRequest(isEdit: isEdit),
            icon: state.busy
                ? const SpinningIcon(icon: Symbols.sync_rounded, size: 20)
                : Icon(
                    isEdit
                        ? Symbols.brush_rounded
                        : Symbols.auto_awesome_rounded,
                  ),
            label: SmoothSwitcher(
              child: Text(
                state.busy ? '处理中…' : (isEdit ? '开始编辑' : '开始生成'),
                key: ValueKey<bool>(state.busy),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
