import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/settings_service.dart';

/// Material Design 3 主题。
class AppTheme {
  AppTheme._();

  /// 可选的种子色（M3 tonal palette 基准）。
  static const List<Color> seedColors = <Color>[
    Color(0xFF6750A4), // 紫罗兰
    Color(0xFF006A6A), // 青碧
    Color(0xFF0061A4), // 海蓝
    Color(0xFF7D5260), // 玫瑰
    Color(0xFF3E6837), // 苔绿
    Color(0xFF9A4520), // 赤陶
    Color(0xFF4B5CCA), // 靛蓝
    Color(0xFF4A4A52), // 石墨
  ];

  static const List<String> seedNames = <String>[
    '紫罗兰',
    '青碧',
    '海蓝',
    '玫瑰',
    '苔绿',
    '赤陶',
    '靛蓝',
    '石墨',
  ];

  static ThemeData build(Brightness brightness, AppSettings settings) {
    final int index = settings.seedColorIndex.clamp(0, seedColors.length - 1);
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: seedColors[index],
      brightness: brightness,
    );
    final bool light = brightness == Brightness.light;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      // 背景由 BackgroundLayer 统一绘制，Scaffold 保持透明。
      scaffoldBackgroundColor: Colors.transparent,
      canvasColor: Colors.transparent,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: light
            ? SystemUiOverlayStyle.dark
            : SystemUiOverlayStyle.light,
        titleTextStyle: TextStyle(
          color: scheme.onSurface,
          fontSize: 22,
          fontWeight: FontWeight.w500,
          letterSpacing: 0,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: scheme.secondaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(showDragHandle: true),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        space: 1,
        thickness: 1,
      ),
    );
  }

  static ThemeData light(AppSettings settings) =>
      build(Brightness.light, settings);

  static ThemeData dark(AppSettings settings) =>
      build(Brightness.dark, settings);
}
