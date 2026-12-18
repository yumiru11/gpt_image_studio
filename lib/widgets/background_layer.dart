import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../services/settings_service.dart';
import '../services/storage_service.dart';
import '../state/app_state.dart';
import 'motion.dart';

/// 应用级背景层：纯色底 + 可选背景图 + 高斯模糊 + 可读性遮罩。
///
/// 模糊强度、遮罩浓度与图片切换都做平滑插值，避免设置时画面跳变。
class BackgroundLayer extends StatelessWidget {
  const BackgroundLayer({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final AppSettings settings = AppScope.of(context).settings;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Brightness brightness = Theme.of(context).brightness;
    final bool hasImage =
        settings.backgroundEnabled &&
        StorageService.backgroundFileExists(settings.backgroundPath);

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        ColoredBox(color: scheme.surface),
        RepaintBoundary(
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: hasImage ? settings.blurSigma : 0),
            duration: Motion.ambient,
            curve: Motion.curve,
            builder: (BuildContext context, double sigma, Widget? image) =>
                ImageFiltered(
              enabled: sigma > 0.05,
              imageFilter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
              child: image!,
            ),
            child: AnimatedSwitcher(
              duration: Motion.ambient,
              switchInCurve: Motion.curve,
              switchOutCurve: Curves.easeInCubic,
              layoutBuilder:
                  (Widget? currentChild, List<Widget> previousChildren) =>
                      Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  ...previousChildren,
                  if (currentChild != null) currentChild,
                ],
              ),
              child: hasImage
                  ? Image.file(
                      File(settings.backgroundPath),
                      key: ValueKey<String>(settings.backgroundPath),
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                      gaplessPlayback: true,
                      errorBuilder: (
                        BuildContext context,
                        Object error,
                        StackTrace? stackTrace,
                      ) => const SizedBox.shrink(),
                    )
                  : const SizedBox.shrink(key: ValueKey<String>('__empty__')),
            ),
          ),
        ),
        TweenAnimationBuilder<double>(
          tween: Tween<double>(
            end: hasImage ? settings.overlayOpacity : 0,
          ),
          duration: Motion.ambient,
          curve: Motion.curve,
          builder: (BuildContext context, double opacity, Widget? _) =>
              ColoredBox(
            color:
                (brightness == Brightness.dark ? Colors.black : Colors.white)
                    .withValues(alpha: opacity),
          ),
        ),
        child,
      ],
    );
  }
}
