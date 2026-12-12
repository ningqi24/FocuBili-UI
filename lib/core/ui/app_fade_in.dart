import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// 入场淡入：内容首次出现时从下方轻微上移并淡入。
///
/// 延迟用 [Interval] 在同一个动画控制器内表达，而不是 [Future.delayed]：
/// 后者会在测试里留下 pending timer，让 pumpAndSettle 报“还有定时器没结束”。
/// 系统开启「减弱动态」时直接显示。
class AppFadeIn extends StatefulWidget {
  /// 创建入场动画容器。
  const AppFadeIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offset = 8,
  });

  /// 被包裹的内容。
  final Widget child;

  /// 开始前的等待时间，用于交错。
  final Duration delay;

  /// 初始纵向位移，正数表示从下方进入。
  final double offset;

  @override
  State<AppFadeIn> createState() => _AppFadeInState();
}

class _AppFadeInState extends State<AppFadeIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  /// 实际动画区间：延迟占前段，真正淡入占后段。
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    final int delayMs = widget.delay.inMilliseconds;
    final int fadeMs = AppDuration.slow.inMilliseconds;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: delayMs + fadeMs),
    );
    // 延迟段动画值为 0，淡入段才推进；这样只有一个控制器、没有额外定时器。
    final double startFraction = delayMs == 0
        ? 0
        : delayMs / (delayMs + fadeMs);
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Interval(startFraction, 1, curve: AppCurves.standard),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final bool reduceMotion =
          MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (reduceMotion) {
        _controller.value = 1;
        return;
      }
      _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (BuildContext context, Widget? child) {
        final double t = _animation.value;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, widget.offset * (1 - t)),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// 列表交错入场：按索引给出递增延迟，超过 [maxStaggered] 后不再累加。
class AppStaggeredFadeIn extends StatelessWidget {
  /// 创建交错入场；[index] 决定延迟档位。
  const AppStaggeredFadeIn({
    super.key,
    required this.child,
    required this.index,
    this.step = const Duration(milliseconds: 40),
    this.maxStaggered = 8,
  });

  /// 被包裹的内容。
  final Widget child;

  /// 在列表中的位置。
  final int index;

  /// 每一档的延迟。
  final Duration step;

  /// 最多错开几项；再多就没有节奏感了，只是变慢。
  final int maxStaggered;

  @override
  Widget build(BuildContext context) {
    final int clamped = index.clamp(0, maxStaggered);
    return AppFadeIn(
      delay: Duration(milliseconds: step.inMilliseconds * clamped),
      child: child,
    );
  }
}
