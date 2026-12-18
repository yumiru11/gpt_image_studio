import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../models/constants.dart';
import '../models/request_params.dart';
import '../state/app_state.dart';
import '../widgets/controls.dart';
import '../widgets/motion.dart';
import '../widgets/parameter_panel.dart';
import '../widgets/pickers.dart';
import '../widgets/prompt_editor.dart';
import '../widgets/result_view.dart';
import '../widgets/submit_bar.dart';

/// 图像编辑页面。
class EditScreen extends StatelessWidget {
  const EditScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Row(
          children: <Widget>[
            Icon(Symbols.brush_rounded, size: 22, color: scheme.primary),
            const SizedBox(width: 10),
            const Text('图像编辑'),
          ],
        ),
        actions: <Widget>[
          IconButton(
            tooltip: '连接设置',
            icon: const Icon(Symbols.settings_rounded),
            onPressed: () => state.setTab(3),
          ),
        ],
      ),
      body: ListView(
        key: const PageStorageKey<String>('edit'),
        padding: const EdgeInsets.only(top: 8, bottom: 28),
        children: <Widget>[
          FadeSlideIn(child: _EditInputs(state: state)),
          FadeSlideIn(
            delay: 70,
            child: PromptEditor(
              params: state.editParams,
              hint: '描述要做的修改……',
              onCommit: state.notify,
            ),
          ),
          FadeSlideIn(
            delay: 140,
            child: ParameterPanel(
              params: state.editParams,
              isEdit: true,
              onChanged: state.notify,
            ),
          ),
          const FadeSlideIn(delay: 210, child: SubmitBar(isEdit: true)),
          const FadeSlideIn(delay: 280, child: ResultView(title: '结果')),
        ],
      ),
    );
  }
}

class _EditInputs extends StatelessWidget {
  const _EditInputs({required this.state});

  final AppState state;

  RequestParams get p => state.editParams;

  void _snack(BuildContext context, String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _addImages(BuildContext context) async {
    try {
      final List<PickedImage> picked = await Pickers.multi();
      if (picked.isEmpty) return;
      final int room = ApiConstants.maxEditImages - p.images.length;
      if (room <= 0) {
        _snack(context, '最多 16 张');
        return;
      }
      p.images.addAll(picked.take(room));
      state.notify();
      if (picked.length > room) {
        _snack(context, '已保留前 $room 张');
      }
    } catch (e) {
      _snack(context, '选择图片失败：$e');
    }
  }

  Future<void> _pickSingle(BuildContext context, {required bool isMask}) async {
    try {
      final PickedImage? picked = await Pickers.single();
      if (picked == null) return;
      if (isMask) {
        p.mask = picked;
        p.markup = null;
      } else {
        p.markup = picked;
        p.mask = null;
      }
      state.notify();
    } catch (e) {
      _snack(context, '选择图片失败：$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return AppCard(
      title: '编辑输入',
      icon: Symbols.add_photo_alternate_rounded,
      children: <Widget>[
        FieldLabel(
          '原图 / 参考图',
          icon: Symbols.photo_library_rounded,
          trailing: '${p.images.length} / 16',
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: <Widget>[
            ...p.images.asMap().entries.map(
              (MapEntry<int, PickedImage> e) => FadeSlideIn(
                key: ValueKey<String>('${e.value.name}_${e.key}'),
                delay: (e.key * 35).clamp(0, 175),
                offset: 8,
                child: _Thumb(
                  image: e.value,
                  badge: '${e.key + 1}',
                  onDelete: () {
                    p.images.removeAt(e.key);
                    state.notify();
                  },
                ),
              ),
            ),
            ActionChip(
              avatar: Icon(
                Symbols.add_rounded,
                size: 18,
                color: scheme.primary,
              ),
              label: const Text('添加图片'),
              onPressed: () => _addImages(context),
            ),
          ],
        ),
        if (p.images.isEmpty)
          const HintBanner(
            text: '请至少添加一张原图',
            icon: Symbols.info_rounded,
          ),
        const Divider(height: 24),
        _SinglePickerRow(
          title: '遮罩',
          icon: Symbols.crop_rounded,
          hint: '透明区域将被重绘',
          image: p.mask,
          enabled: p.markup == null,
          onPick: () => _pickSingle(context, isMask: true),
          onClear: () {
            p.mask = null;
            state.notify();
          },
        ),
        const SizedBox(height: 8),
        _SinglePickerRow(
          title: '标记层',
          icon: Symbols.draw_rounded,
          hint: '标注需要修改的区域',
          image: p.markup,
          enabled: p.mask == null,
          onPick: () => _pickSingle(context, isMask: false),
          onClear: () {
            p.markup = null;
            state.notify();
          },
        ),
        if (p.mask != null && p.mask?.hasAlphaChannel == false)
          const HintBanner(
            text: '所选遮罩缺少 alpha 通道，重绘区域可能不符合预期',
            icon: Symbols.warning_rounded,
            warning: true,
          ),
      ],
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({
    required this.image,
    required this.badge,
    required this.onDelete,
  });

  final PickedImage image;
  final String badge;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        Container(
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: scheme.outlineVariant),
            image: DecorationImage(
              image: MemoryImage(image.bytes),
              fit: BoxFit.cover,
            ),
          ),
        ),
        Positioned(
          left: 4,
          top: 4,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: scheme.primaryContainer.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              badge,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: scheme.onPrimaryContainer),
            ),
          ),
        ),
        Positioned(
          right: -6,
          top: -6,
          child: IconButton.filledTonal(
            icon: const Icon(Symbols.close_rounded, size: 16),
            tooltip: '移除',
            visualDensity: VisualDensity.compact,
            onPressed: onDelete,
          ),
        ),
      ],
    );
  }
}

class _SinglePickerRow extends StatelessWidget {
  const _SinglePickerRow({
    required this.title,
    required this.icon,
    required this.hint,
    required this.image,
    required this.enabled,
    required this.onPick,
    required this.onClear,
  });

  final String title;
  final IconData icon;
  final String hint;
  final PickedImage? image;
  final bool enabled;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return AnimatedOpacity(
      opacity: enabled ? 1 : 0.45,
      duration: Motion.state,
      curve: Motion.curve,
      child: Row(
        children: <Widget>[
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: scheme.outlineVariant),
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
              image: image == null
                  ? null
                  : DecorationImage(
                      image: MemoryImage(image!.bytes),
                      fit: BoxFit.cover,
                    ),
            ),
            child: image == null
                ? Icon(icon, size: 22, color: scheme.onSurfaceVariant)
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 2),
                Text(
                  enabled ? hint : '已设置另一图层',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          if (image != null)
            IconButton(
              tooltip: '清除',
              icon: const Icon(Symbols.close_rounded),
              onPressed: enabled ? onClear : null,
            ),
          FilledButton.tonalIcon(
            onPressed: enabled ? onPick : null,
            icon: const Icon(Symbols.add_photo_alternate_rounded),
            label: Text(image == null ? '选择' : '更换'),
          ),
        ],
      ),
    );
  }
}
