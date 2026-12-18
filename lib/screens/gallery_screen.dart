import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../models/api_result.dart';
import '../services/storage_service.dart';
import '../state/app_state.dart';
import '../widgets/motion.dart';

/// 历史结果画廊：网格预览、详情、保存到相册、删除与清空。
class GalleryScreen extends StatelessWidget {
  const GalleryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final List<GalleryEntry> entries = state.gallery;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Row(
          children: <Widget>[
            Icon(
              Symbols.photo_library_rounded,
              size: 22,
              color: scheme.primary,
            ),
            const SizedBox(width: 10),
            Text('画廊 · ${entries.length}'),
          ],
        ),
        actions: <Widget>[
          if (entries.isNotEmpty)
            IconButton(
              tooltip: '清空画廊',
              icon: const Icon(Symbols.delete_sweep_rounded),
              onPressed: () => _confirmClear(context, state),
            ),
        ],
      ),
      body: SmoothSwitcher(
        duration: Motion.ambient,
        child: entries.isEmpty
            ? const SizedBox.expand(
                key: ValueKey<String>('empty'),
                child: _EmptyGallery(),
              )
            : SizedBox.expand(
                key: const ValueKey<String>('grid'),
                child: GridView.builder(
                  key: const PageStorageKey<String>('gallery'),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                  gridDelegate:
                      const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 210,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.78,
                  ),
                  itemCount: entries.length,
                  itemBuilder: (BuildContext context, int index) =>
                      _GalleryTile(entry: entries[index]),
                ),
              ),
      ),
    );
  }

  Future<void> _confirmClear(BuildContext context, AppState state) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        icon: const Icon(Symbols.delete_sweep_rounded),
        title: const Text('清空画廊'),
        content: const Text('将删除全部记录及本地文件，且无法恢复。'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('清空'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    for (final GalleryEntry e in List<GalleryEntry>.from(state.gallery)) {
      await _deleteFile(e);
    }
    state.clearGallery();
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('画廊已清空')));
    }
  }

  /// 删除记录对应的本地文件（文件缺失时静默忽略）。
  static Future<void> _deleteFile(GalleryEntry e) async {
    try {
      final File f = File(e.filePath);
      if (await f.exists()) await f.delete();
    } catch (_) {
      // 文件已被系统清理或被用户手动移除时不影响记录删除。
    }
  }
}

class _EmptyGallery extends StatelessWidget {
  const _EmptyGallery();

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Symbols.photo_library_rounded,
              size: 64,
              color: scheme.primary.withValues(alpha: 0.55),
            ),
            const SizedBox(height: 16),
            Text('还没有生成记录', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              '生成或编辑的结果会保存在这里',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _GalleryTile extends StatelessWidget {
  const _GalleryTile({required this.entry});

  final GalleryEntry entry;

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final File file = File(entry.filePath);
    final bool exists = file.existsSync();

    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      color: scheme.surfaceContainerLow.withValues(alpha: 0.90),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: InkWell(
        onTap: () => _openDetail(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  _Thumb(entry: entry, file: file, exists: exists),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: IconButton.filledTonal(
                      tooltip: '删除记录',
                      icon: const Icon(Symbols.delete_rounded, size: 18),
                      style: IconButton.styleFrom(
                        backgroundColor: scheme.surface.withValues(alpha: 0.85),
                        minimumSize: const Size(34, 34),
                        padding: EdgeInsets.zero,
                      ),
                      onPressed: () => _remove(context, state),
                    ),
                  ),
                  Positioned(
                    left: 8,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.secondaryContainer.withValues(
                          alpha: 0.92,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            entry.isEdit
                                ? Symbols.brush_rounded
                                : Symbols.auto_awesome_rounded,
                            size: 13,
                            color: scheme.onSecondaryContainer,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            entry.isEdit ? '编辑' : '生成',
                            style: TextStyle(
                              fontSize: 11,
                              color: scheme.onSecondaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    entry.prompt.isEmpty ? '（无提示词）' : entry.prompt,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${entry.model} · ${entry.format.toUpperCase()} · '
                    '${_formatTime(entry.createdAt)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _remove(BuildContext context, AppState state) async {
    await GalleryScreen._deleteFile(entry);
    state.removeGalleryEntry(entry);
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('记录已删除')));
    }
  }

  void _openDetail(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext ctx) => _DetailSheet(entry: entry),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.entry, required this.file, required this.exists});

  final GalleryEntry entry;
  final File file;
  final bool exists;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    if (entry.isVector) {
      return _Placeholder(
        icon: Symbols.draw_rounded,
        text: 'SVG 矢量',
        color: scheme.primary,
      );
    }
    if (!exists) {
      return _Placeholder(
        icon: Symbols.image_rounded,
        text: '文件已丢失',
        color: scheme.onSurfaceVariant,
      );
    }
    return Image.file(
      file,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      errorBuilder: (BuildContext context, Object error, StackTrace? stack) =>
          _Placeholder(
            icon: Symbols.image_rounded,
            text: '无法预览',
            color: scheme.onSurfaceVariant,
          ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({
    required this.icon,
    required this.text,
    required this.color,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 38, color: color.withValues(alpha: 0.8)),
            const SizedBox(height: 6),
            Text(
              text,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailSheet extends StatelessWidget {
  const _DetailSheet({required this.entry});

  final GalleryEntry entry;

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final File file = File(entry.filePath);
    final double previewHeight = MediaQuery.of(context).size.height * 0.38;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(Symbols.image_rounded, size: 20, color: scheme.primary),
                const SizedBox(width: 8),
                Text('结果详情', style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                height: previewHeight,
                child: _LargePreview(entry: entry, file: file),
              ),
            ),
            const SizedBox(height: 14),
            _MetaRow(
              icon: Symbols.notes_rounded,
              label: '提示词',
              value: entry.prompt.isEmpty ? '（无）' : entry.prompt,
            ),
            _MetaRow(
              icon: Symbols.badge_rounded,
              label: '模型',
              value: entry.model,
            ),
            _MetaRow(
              icon: entry.isEdit
                  ? Symbols.brush_rounded
                  : Symbols.auto_awesome_rounded,
              label: '类型 / 格式',
              value:
                  '${entry.isEdit ? '图像编辑' : '文生图'} · '
                  '${entry.format.toUpperCase()}',
            ),
            _MetaRow(
              icon: Symbols.schedule_rounded,
              label: '创建时间',
              value: _formatTime(entry.createdAt),
            ),
            _MetaRow(
              icon: Symbols.storage_rounded,
              label: '本地路径',
              value: entry.filePath,
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                if (!entry.isVector)
                  FilledButton.tonalIcon(
                    onPressed: () => _saveToGallery(context),
                    icon: const Icon(Symbols.download_rounded),
                    label: const Text('保存到相册'),
                  ),
                OutlinedButton.icon(
                  onPressed: () => _copySource(context),
                  icon: const Icon(Symbols.content_copy_rounded),
                  label: Text(entry.isVector ? '复制 SVG 源码' : '复制提示词'),
                ),
                TextButton.icon(
                  onPressed: () async {
                    await GalleryScreen._deleteFile(entry);
                    state.removeGalleryEntry(entry);
                    if (context.mounted) Navigator.of(context).pop();
                  },
                  icon: const Icon(Symbols.delete_rounded),
                  label: const Text('删除记录'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveToGallery(BuildContext context) async {
    if (entry.isVector) return;
    try {
      final bool granted =
          await StorageService.hasGalleryAccess() ||
          await StorageService.requestGalleryAccess();
      if (!granted) {
        _snack(context, '未获得相册写入权限');
        return;
      }
      await StorageService.saveToGallery(entry.filePath);
      _snack(context, '已保存到系统相册');
    } catch (e) {
      _snack(context, '保存失败：$e');
    }
  }

  Future<void> _copySource(BuildContext context) async {
    String text;
    if (entry.isVector) {
      try {
        text = await File(entry.filePath).readAsString();
      } catch (_) {
        text = '';
      }
    } else {
      text = entry.prompt;
    }
    await Clipboard.setData(ClipboardData(text: text));
    _snack(context, entry.isVector ? 'SVG 源码已复制' : '提示词已复制');
  }

  void _snack(BuildContext context, String text) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }
}

class _LargePreview extends StatelessWidget {
  const _LargePreview({required this.entry, required this.file});

  final GalleryEntry entry;
  final File file;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    if (entry.isVector) {
      return _Placeholder(
        icon: Symbols.draw_rounded,
        text: 'SVG 矢量图',
        color: scheme.primary,
      );
    }
    if (!file.existsSync()) {
      return _Placeholder(
        icon: Symbols.image_rounded,
        text: '文件已丢失',
        color: scheme.onSurfaceVariant,
      );
    }
    return InteractiveViewer(
      maxScale: 5,
      child: Center(
        child: Image.file(
          file,
          fit: BoxFit.contain,
          gaplessPlayback: true,
          errorBuilder:
              (BuildContext context, Object error, StackTrace? stack) =>
                  _Placeholder(
                    icon: Symbols.image_rounded,
                    text: '无法预览',
                    color: scheme.onSurfaceVariant,
                  ),
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 17, color: scheme.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 2),
                SelectableText(
                  value,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurface, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _formatTime(int ms) {
  if (ms <= 0) return '—';
  final DateTime d = DateTime.fromMillisecondsSinceEpoch(ms);
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)} '
      '${two(d.hour)}:${two(d.minute)}';
}
