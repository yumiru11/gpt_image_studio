import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../state/app_state.dart';
import '../widgets/motion.dart';
import '../widgets/parameter_panel.dart';
import '../widgets/prompt_editor.dart';
import '../widgets/result_view.dart';
import '../widgets/submit_bar.dart';

/// 文生图页面。
class GenerateScreen extends StatelessWidget {
  const GenerateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Row(
          children: <Widget>[
            Icon(Symbols.auto_awesome_rounded, size: 22, color: scheme.primary),
            const SizedBox(width: 10),
            const Text('生成图像'),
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
        key: const PageStorageKey<String>('generate'),
        padding: const EdgeInsets.only(top: 8, bottom: 28),
        children: <Widget>[
          FadeSlideIn(
            child: PromptEditor(params: state.genParams, onCommit: state.notify),
          ),
          FadeSlideIn(
            delay: 70,
            child: ParameterPanel(
              params: state.genParams,
              isEdit: false,
              onChanged: state.notify,
            ),
          ),
          const FadeSlideIn(delay: 140, child: SubmitBar(isEdit: false)),
          const FadeSlideIn(delay: 210, child: ResultView(title: '结果')),
        ],
      ),
    );
  }
}
