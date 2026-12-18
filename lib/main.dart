import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import 'app.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 确保三种 Material Symbols 字体样式都参与编译期图标 tree-shaking。
  Symbols.forceCompileTimeTreeShaking();

  final AppState state = await AppState.create();
  runApp(GptImageApp(state: state));
}
