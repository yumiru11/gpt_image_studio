import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../models/constants.dart';
import '../models/request_params.dart';
import 'controls.dart';

/// 提示词编辑器：大号多行输入框，输入时不触发全局重建，失焦/提交时持久化。
class PromptEditor extends StatefulWidget {
  const PromptEditor({
    super.key,
    required this.params,
    required this.onCommit,
    this.hint = '描述画面内容……',
  });

  final RequestParams params;
  final VoidCallback onCommit;
  final String hint;

  @override
  State<PromptEditor> createState() => _PromptEditorState();
}

class _PromptEditorState extends State<PromptEditor> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.params.prompt);
  }

  @override
  void didUpdateWidget(covariant PromptEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.params.prompt != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.params.prompt,
        selection: TextSelection.collapsed(offset: widget.params.prompt.length),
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
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return AppCard(
      title: '提示词',
      icon: Symbols.text_fields_rounded,
      trailing: Text(
        '${_controller.text.length} 字',
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: scheme.primary),
      ),
      children: <Widget>[
        TextField(
          controller: _controller,
          maxLines: 6,
          minLines: 4,
          maxLength: ApiConstants.maxPromptLength,
          textInputAction: TextInputAction.done,
          onChanged: (String v) {
            widget.params.prompt = v;
            setState(() {}); // 仅刷新字数，不触发全局重建
          },
          onEditingComplete: () {
            FocusScope.of(context).unfocus();
            widget.onCommit();
          },
          decoration: InputDecoration(
            hintText: widget.hint,
            alignLabelWithHint: true,
            contentPadding: const EdgeInsets.all(14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            filled: true,
            fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            FilledButton.tonalIcon(
              onPressed: () {
                _controller.clear();
                widget.params.prompt = '';
                setState(() {});
                widget.onCommit();
              },
              icon: const Icon(Symbols.close_rounded),
              label: const Text('清空'),
            ),
          ],
        ),
      ],
    );
  }
}
