import 'package:flutter/material.dart';

/// 统一动效参数：短促、缓出，位移克制。
abstract final class Motion {
  static const Duration page = Duration(milliseconds: 260);
  static const Duration reveal = Duration(milliseconds: 320);
  static const Duration state = Duration(milliseconds: 220);
  static const Duration ambient = Duration(milliseconds: 420);
  static const Curve curve = Curves.easeOutCubic;
}

/// 交错入场：淡入 + 轻微上移。
///
/// [delay] 以毫秒为单位把动画整体后移，用于列表错峰；动画自身时长固定，
/// 不使用额外定时器，测试环境下的 pumpAndSettle 可以正常收敛。
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = 0,
    this.offset = 14,
  });

  final Widget child;
  final int delay;
  final double offset;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    final int total = Motion.reveal.inMilliseconds + widget.delay;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: total),
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Interval(
        widget.delay / total,
        1,
        curve: Motion.curve,
      ),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _animation,
      child: AnimatedBuilder(
        animation: _animation,
        builder: (BuildContext context, Widget? child) => Transform.translate(
          offset: Offset(0, widget.offset * (1 - _animation.value)),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}

/// 状态切换：淡入淡出 + 极小位移，child 需带 Key 才能触发过渡。
class SmoothSwitcher extends StatelessWidget {
  const SmoothSwitcher({
    super.key,
    required this.child,
    this.duration = Motion.state,
    this.vertical = 0.015,
    this.center = true,
  });

  final Widget child;
  final Duration duration;
  final double vertical;
  final bool center;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: Motion.curve,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (Widget? currentChild, List<Widget> previousChildren) =>
          Stack(
        alignment: center ? Alignment.center : Alignment.topLeft,
        children: <Widget>[
          ...previousChildren,
          if (currentChild != null) currentChild,
        ],
      ),
      transitionBuilder: (Widget child, Animation<double> animation) =>
          FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: Offset(0, vertical),
            end: Offset.zero,
          ).animate(
            CurvedAnimation(parent: animation, curve: Motion.curve),
          ),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// 请求进行中的持续旋转图标；仅在 busy 状态下挂载。
class SpinningIcon extends StatefulWidget {
  const SpinningIcon({super.key, required this.icon, this.size = 20});

  final IconData icon;
  final double size;

  @override
  State<SpinningIcon> createState() => _SpinningIconState();
}

class _SpinningIconState extends State<SpinningIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _controller,
      child: Icon(widget.icon, size: widget.size),
    );
  }
}
