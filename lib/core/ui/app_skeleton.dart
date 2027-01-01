import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// 骨架屏：用渐变位移代替转圈，让等待期间的界面结构先出现。
///
/// 只用 [AnimationController] 与 [ShaderMask]，不引入任何依赖。
/// 系统开启「减弱动态」时自动换成静态灰块，避免持续动画。
class AppSkeleton extends StatefulWidget {
  /// 创建骨架块；[width] 为空时撑满父容器。
  const AppSkeleton({
    super.key,
    this.width,
    this.height = 16,
    this.borderRadius,
  });

  /// 宽度；为空表示占满可用宽度。
  final double? width;

  /// 高度。
  final double height;

  /// 圆角；默认按高度自动取一半的圆角，最长不超过 10。
  final BorderRadius? borderRadius;

  @override
  State<AppSkeleton> createState() => _AppSkeletonState();
}

class _AppSkeletonState extends State<AppSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppDuration.breathe,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 尊重系统的「减弱动态」设置：开启时不跑循环动画。
    final bool reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _controller.stop();
      _controller.value = 0.5;
    } else if (!_controller.isAnimating) {
      // 同极光：无限循环会让 pumpAndSettle 超时，测试里保持静态。
      if (!_isTestEnvironment) {
        _controller.repeat();
      }
    }
  }

  /// 与极光背景同一判断：测试里不跑循环动画，否则 pumpAndSettle 永不返回。
  static bool get _isTestEnvironment {
    final String name = WidgetsBinding.instance.runtimeType.toString();
    return name == 'AutomatedTestWidgetsFlutterBinding' ||
        name == 'LiveTestWidgetsFlutterBinding';
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppSemanticOpacity opacity = context.tokens.opacity;
    final Color base = theme.colorScheme.onSurface.withValues(
      alpha: opacity.skeletonBase,
    );
    final Color highlight = theme.colorScheme.onSurface.withValues(
      alpha: opacity.skeletonHighlight,
    );
    final BorderRadius radius =
        widget.borderRadius ??
        BorderRadius.circular((widget.height / 2).clamp(4, 10).toDouble());
    final Widget block = SizedBox(
      width: widget.width,
      height: widget.height,
      child: DecoratedBox(
        decoration: BoxDecoration(color: base, borderRadius: radius),
      ),
    );
    final bool reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) return block;
    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, Widget? child) {
        // 用一条斜向高光扫过，比整体明暗闪烁更柔和。
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (Rect bounds) {
            final double t = _controller.value;
            return LinearGradient(
              begin: Alignment(-1.6 + 2.8 * t, -0.4),
              end: Alignment(-0.6 + 2.8 * t, 0.4),
              colors: <Color>[base, highlight, base],
              stops: const <double>[0.0, 0.5, 1.0],
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: block,
    );
  }
}

/// 卡片列表占位：按真实布局给出一屏骨架，减少加载完成时的跳变。
class AppSkeletonList extends StatelessWidget {
  /// 创建占位列表；[itemCount] 控制屏上大约几块。
  const AppSkeletonList({
    super.key,
    this.itemCount = 4,
    this.itemHeight = 88,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSpacing.lg,
      vertical: AppSpacing.md,
    ),
  });

  /// 占位条目数量。
  final int itemCount;

  /// 每条占位高度。
  final double itemHeight;

  /// 列表内边距。
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    // 用可滚动列表而不是 Column：占位块总高经常超过一屏，
    // Column 会直接抛 RenderFlex overflow。
    return ListView.builder(
      padding: padding,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: itemCount,
      itemBuilder: (BuildContext context, int index) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: AppSkeleton(height: itemHeight, borderRadius: AppRadius.cardAll),
      ),
    );
  }
}
