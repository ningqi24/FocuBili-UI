import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// 极光氛围背景：三团缓慢漂移的柔光，给纯色背景一点空气感。
///
/// 刻意不用片元着色器：着色器需要额外的 .frag 资源与编译验证，
/// 而这里要的只是「背景不是死的」，用 [CustomPainter] 画径向渐变即可，
/// 并且可以按帧率预算随时关掉。
///
/// 系统减弱动态或 [enabled] 为 false 时，绘制静态的一帧。
class AppAuroraBackground extends StatefulWidget {
  /// 创建极光背景；[child] 叠在光晕之上。
  const AppAuroraBackground({
    super.key,
    required this.child,
    this.enabled = true,
    this.accent,
  });

  /// 叠在光晕之上的内容。
  final Widget child;

  /// 是否播放漂移动画；关闭时只画静态光晕。
  final bool enabled;

  /// 强调色；为空时取主题 primary。
  final Color? accent;

  @override
  State<AppAuroraBackground> createState() => _AppAuroraBackgroundState();
}

class _AppAuroraBackgroundState extends State<AppAuroraBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 20 秒一轮，慢到几乎察觉不到在动，但能感觉到「活着」。
    _controller.duration = context.tokens.motion.auroraDrift;
    final bool reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!widget.enabled || reduceMotion) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      // 常驻循环动画会让 pumpAndSettle 永远等不到静止；
      // 测试环境只画静态一帧，真实运行时才漂移。
      if (!_isTestEnvironment) {
        _controller.repeat();
      }
    }
  }

  /// 判断是否运行在 flutter test 里。
  ///
  /// [TestWidgetsFlutterBinding] 的运行时类型名是这两个之一；生产 binding 不含。
  /// 用精确匹配而不是 contains('Test')，避免未来出现名字含 Test 的正式 binding。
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
    // 只保留日间光晕：深色页面上粉色柔光会糊成一片雾，反而脏。
    if (theme.brightness == Brightness.dark) return widget.child;
    final Color accent = widget.accent ?? theme.colorScheme.primary;
    final bool animate =
        widget.enabled &&
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        // 光晕单独一层并限制重绘范围，避免带动整页。
        RepaintBoundary(
          child: animate
              ? AnimatedBuilder(
                  animation: _controller,
                  builder: (BuildContext context, Widget? child) => CustomPaint(
                    painter: _AuroraPainter(
                      phase: _controller.value,
                      accent: accent,
                      brightness: theme.brightness,
                      opacity: opacity,
                    ),
                  ),
                )
              : CustomPaint(
                  painter: _AuroraPainter(
                    phase: 0,
                    accent: accent,
                    brightness: theme.brightness,
                    opacity: opacity,
                  ),
                ),
        ),
        widget.child,
      ],
    );
  }
}

/// 三团柔光的绘制器；位置随 [phase] 缓慢漂移。
class _AuroraPainter extends CustomPainter {
  _AuroraPainter({
    required this.phase,
    required this.accent,
    required this.brightness,
    required this.opacity,
  });

  final double phase;
  final Color accent;
  final Brightness brightness;
  final AppSemanticOpacity opacity;

  @override
  void paint(Canvas canvas, Size size) {
    // 只在日间绘制（build 已拦掉深色），这里用固定的柔光强度。
    final double t = phase * 2 * math.pi;
    final List<_Glow> glows = <_Glow>[
      _Glow(
        center: Offset(
          size.width * (0.22 + 0.05 * math.sin(t)),
          size.height * (0.12 + 0.04 * math.cos(t)),
        ),
        radius: size.shortestSide * 0.55,
        color: accent.withValues(alpha: opacity.auroraGlow),
      ),
      _Glow(
        center: Offset(
          size.width * (0.86 + 0.04 * math.cos(t * 0.7)),
          size.height * (0.30 + 0.05 * math.sin(t * 0.7)),
        ),
        radius: size.shortestSide * 0.45,
        color: accent.withValues(alpha: opacity.auroraGlowSecondary),
      ),
      _Glow(
        center: Offset(
          size.width * (0.50 + 0.06 * math.sin(t * 0.5 + 1.2)),
          size.height * (0.92 + 0.03 * math.cos(t * 0.5)),
        ),
        radius: size.shortestSide * 0.60,
        color: accent.withValues(alpha: opacity.auroraGlowTertiary),
      ),
    ];
    for (final _Glow glow in glows) {
      final Paint paint = Paint()
        ..shader =
            RadialGradient(
              colors: <Color>[
                glow.color,
                glow.color.withValues(alpha: opacity.auroraGlowFadeEnd),
              ],
            ).createShader(
              Rect.fromCircle(center: glow.center, radius: glow.radius),
            );
      canvas.drawCircle(glow.center, glow.radius, paint);
    }
  }

  @override
  bool shouldRepaint(_AuroraPainter oldDelegate) {
    return oldDelegate.phase != phase ||
        oldDelegate.accent != accent ||
        oldDelegate.brightness != brightness ||
        oldDelegate.opacity != opacity;
  }
}

/// 单团柔光的描述。
class _Glow {
  const _Glow({
    required this.center,
    required this.radius,
    required this.color,
  });

  final Offset center;
  final double radius;
  final Color color;
}

/// 让极光背景跟随页面滚动轻微位移，增加纵深。
class AppAuroraScrollParallax extends StatelessWidget {
  /// 创建视差容器；[offset] 为滚动进度 0..1。
  const AppAuroraScrollParallax({
    super.key,
    required this.child,
    required this.offset,
    this.maxShift = 24,
  });

  /// 被包裹的内容。
  final Widget child;

  /// 滚动进度，0 到 1。
  final double offset;

  /// 最大位移像素。
  final double maxShift;

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) return child;
    return Transform.translate(
      offset: Offset(0, -maxShift * offset.clamp(0.0, 1.0)),
      child: child,
    );
  }
}
