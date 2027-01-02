import 'dart:async';

import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import 'splash_handwriting.dart';

/// 启动页：白底上用手写动画写出「FocuBili」，写完停留片刻再交给主界面。
class SplashScreen extends StatefulWidget {
  /// 创建启动页；动画时长可通过 [duration] 缩短，便于测试。
  const SplashScreen({super.key, this.duration});

  /// 笔画从空白写到完整的时长；为空时取语义动效 token。
  final Duration? duration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.duration = widget.duration ?? context.tokens.motion.splashWrite;
    if (!_started) {
      _started = true;
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    // 品牌色随用户强调色与明暗变化；背景恒白，与原生启动图同色，避免切换时闪烁。
    final Color ink = tokens.colors.splashInk;
    return Scaffold(
      backgroundColor: tokens.colors.splashBackground,
      body: Center(
        // 尺寸只算一次：LayoutBuilder 放在动画外面，避免每帧重新布局。
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double width = constraints.maxWidth * 0.74;
            final double height =
                width *
                (SplashHandwriting.glyphHeight / SplashHandwriting.wordWidth);
            return SizedBox(
              width: width,
              height: height,
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (BuildContext context, Widget? child) {
                    // easeInOutCubic：起笔稍慢、中段流畅、收笔回缓。
                    final double eased = context
                        .motionCurve(tokens.motion.easeInOutCubic)
                        .transform(_controller.value);
                    return CustomPaint(
                      key: const Key('splash-handwriting'),
                      painter: SplashHandwriting.painter(
                        progress: eased,
                        color: ink,
                        // 线条加粗：约屏宽 1.9%，字号高度约 90px 时约 8px。
                        strokeWidth: width * 0.026,
                      ),
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// 启动门控：至少展示最短时长，并等待全部启动资源加载完成后再显示主界面。
class SplashGate extends StatefulWidget {
  /// 创建启动门控；测试或桌面调试可关闭启动页直接显示子组件。
  const SplashGate({
    super.key,
    required this.child,
    this.enabled = true,
    this.warmUp,
  });

  final Widget child;
  final bool enabled;

  /// 与启动动画并行的资源加载；全部完成后才切换主界面。
  final Future<void> Function()? warmUp;

  @override
  State<SplashGate> createState() => _SplashGateState();
}

/// 协调书写动画、停留与资源加载，最后淡出到主界面。
class _SplashGateState extends State<SplashGate> {
  /// 资源加载的最长等待；插件 Future 卡住时也要放行，避免永久停留启动页。
  static const Duration _warmUpTimeout = Duration(
    seconds: 8, // token-allow: 逻辑超时，启动预热最长等待 8 秒
  );

  bool _ready = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    if (!widget.enabled) {
      _ready = true;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.enabled || _started) {
      return;
    }
    _started = true;
    unawaited(_runStartup());
  }

  /// 资源加载与动画时序并行；失败或超时都放行，避免首屏出现占位或卡死。
  Future<void> _runStartup() async {
    final Future<void> warmUp = _warmUpSafely();
    await Future.wait<void>(<Future<void>>[
      Future<void>.delayed(
        context.tokens.motion.splashWrite + context.tokens.motion.splashHold,
      ),
      warmUp,
    ]);
    if (mounted) {
      setState(() => _ready = true);
    }
  }

  /// 预热失败或超过等待上限都放行主界面，避免启动页永久停留。
  Future<void> _warmUpSafely() async {
    final Future<void> task = widget.warmUp?.call() ?? Future<void>.value();
    try {
      await task.timeout(_warmUpTimeout);
    } catch (_) {
      // 忽略失败与超时，主界面照常显示。
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: context.tokens.motion.splashSwitch,
      child: _ready
          ? widget.child
          : const SplashScreen(key: ValueKey<String>('splash-screen')),
    );
  }
}
