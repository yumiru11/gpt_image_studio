import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../models/api_result.dart';
import '../state/app_state.dart';
import 'controls.dart';
import 'motion.dart';

/// 结果、进度与错误展示区。
class ResultView extends StatelessWidget {
  const ResultView({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SmoothSwitcher(
          child: state.busy
              ? SizedBox(
                  key: const ValueKey<String>('busy'),
                  width: double.infinity,
                  child: Column(
                    children: <Widget>[
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: const LinearProgressIndicator(minHeight: 4),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Icon(
                            Symbols.auto_awesome_rounded,
                            size: 16,
                            color: scheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            state.partialPreview != null
                                ? '部分图预览'
                                : '正在生成…',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                )
              : const SizedBox.shrink(key: ValueKey<String>('idle')),
        ),
        SmoothSwitcher(
          child: state.partialPreview != null
              ? _PreviewTile(
                  key: const ValueKey<String>('partial'),
                  bytes: state.partialPreview!,
                )
              : const SizedBox.shrink(key: ValueKey<String>('no_partial')),
        ),
        SmoothSwitcher(
          child: state.errorMessage != null
              ? HintBanner(
                  key: ValueKey<String>('error_${state.errorMessage}'),
                  text: state.errorMessage!,
                  icon: Symbols.error_rounded,
                  warning: true,
                )
              : const SizedBox.shrink(key: ValueKey<String>('no_error')),
        ),
        SmoothSwitcher(
          child: state.infoMessage != null
              ? HintBanner(
                  key: ValueKey<String>('info_${state.infoMessage}'),
                  text: state.infoMessage!,
                  icon: Symbols.check_circle_rounded,
                )
              : const SizedBox.shrink(key: ValueKey<String>('no_info')),
        ),
        SmoothSwitcher(
          duration: Motion.ambient,
          child: state.lastResult != null
              ? SizedBox(
                  key: ObjectKey(state.lastResult),
                  width: double.infinity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                        child: Text(
                          '$title · ${state.lastResult!.images.length} 张',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      ...state.lastResult!.images.asMap().entries.map(
                        (MapEntry<int, GeneratedImage> e) => _ResultTile(
                          image: e.value,
                          index: e.key,
                        ),
                      ),
                    ],
                  ),
                )
              : const SizedBox.shrink(key: ValueKey<String>('no_result')),
        ),
      ],
    );
  }
}

class _PreviewTile extends StatelessWidget {
  const _PreviewTile({super.key, required this.bytes});

  final Uint8List bytes;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      title: '生成过程',
      icon: Symbols.waves_rounded,
      dense: true,
      children: <Widget>[
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.memory(
            bytes,
            fit: BoxFit.contain,
            gaplessPlayback: true,
          ),
        ),
      ],
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.image, required this.index});

  final GeneratedImage image;
  final int index;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final String sizeKb = (image.bytes.length / 1024).toStringAsFixed(1);

    return AppCard(
      title: '结果 ${index + 1} · ${image.format.toUpperCase()}',
      icon: image.isVector ? Symbols.draw_rounded : Symbols.image_rounded,
      subtitle: '$sizeKb KB${image.revisedPrompt == null ? '' : ' · 含修订提示词'}',
      children: <Widget>[
        if (image.isVector)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: SelectableText(
              image.svgText ?? '',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(fontFamily: 'monospace', fontSize: 11),
              maxLines: 14,
            ),
          )
        else
          GestureDetector(
            onTap: () => _openViewer(context),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(
                image.bytes,
                fit: BoxFit.contain,
                gaplessPlayback: true,
                errorBuilder:
                    (BuildContext context, Object error, StackTrace? stack) =>
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              Icon(
                                Symbols.error_rounded,
                                color: scheme.error,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              const Text('无法预览，请保存后查看'),
                            ],
                          ),
                        ),
              ),
            ),
          ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            if (!image.isVector)
              FilledButton.tonalIcon(
                onPressed: () => _saveToGallery(context),
                icon: const Icon(Symbols.download_rounded),
                label: const Text('保存到相册'),
              ),
            OutlinedButton.icon(
              onPressed: () => _copySource(context),
              icon: const Icon(Symbols.content_copy_rounded),
              label: Text(image.isVector ? '复制 SVG 源码' : '复制 Base64'),
            ),
            if (!image.isVector)
              IconButton.filledTonal(
                onPressed: () => _openViewer(context),
                icon: const Icon(Symbols.fullscreen_rounded),
                tooltip: '全屏查看',
              ),
          ],
        ),
      ],
    );
  }

  void _openViewer(BuildContext context) {
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: '关闭',
      barrierColor: Colors.black,
      transitionDuration: Motion.ambient,
      pageBuilder: (BuildContext context, Animation<double> animation,
              Animation<double> secondaryAnimation) =>
          Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: InteractiveViewer(
                maxScale: 6,
                child: Center(child: Image.memory(image.bytes)),
              ),
            ),
            Positioned(
              top: 8,
              left: 8,
              child: SafeArea(
                child: IconButton.filled(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Symbols.close_rounded),
                  tooltip: '关闭',
                ),
              ),
            ),
          ],
        ),
      ),
      transitionBuilder: (
        BuildContext context,
        Animation<double> animation,
        Animation<double> secondaryAnimation,
        Widget child,
      ) =>
          FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.92, end: 1).animate(
            CurvedAnimation(parent: animation, curve: Motion.curve),
          ),
          child: child,
        ),
      ),
    );
  }

  Future<void> _copySource(BuildContext context) async {
    final String text = image.isVector
        ? (image.svgText ?? '')
        : Uri.dataFromBytes(image.bytes).toString();
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(image.isVector ? 'SVG 源码已复制' : 'Base64 已复制')),
      );
    }
  }

  Future<void> _saveToGallery(BuildContext context) async {
    try {
      final String name = 'gpt_image_${DateTime.now().millisecondsSinceEpoch}';
      await Gal.putImageBytes(image.bytes, name: name);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('已保存到系统相册')));
      }
    } on GalException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('保存失败：${e.type.message}')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('保存失败：$e')));
      }
    }
  }
}
