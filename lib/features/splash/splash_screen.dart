import 'dart:async';

import 'package:flutter/material.dart';

import 'splash_handwriting.dart';

/// 启动页：白底上用手写动画写出「FocuBili」，写完停留片刻再交给主界面。
class SplashScreen extends StatefulWidget {
  /// 创建启动页；动画时长可通过 [duration] 缩短，便于测试。
  const SplashScreen({super.key, this.duration = _defaultDuration});

  /// 默认书写时长；写完后的停留与淡出由 [SplashGate] 统一控制。
  static const Duration _defaultDuration = Duration(milliseconds: 1600);

  /// 笔画从空白写到完整的时长。
  final Duration duration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 品牌色：深色模式用更亮的粉保证对比度，浅色直接用 B站粉。
    final Color ink = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFFFFB3C8)
        : const Color(0xFFFB7299);
    return Scaffold(
      // 与原生启动背景同色，避免从系统启动屏切过来时闪一下。
      backgroundColor: Colors.white,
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
                    final double eased = Curves.easeInOutCubic.transform(
                      _controller.value,
                    );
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
  /// 手写动画本身的时长；与 [SplashScreen] 的默认值保持一致。
  static const Duration _writeDuration = Duration(milliseconds: 1600);

  /// 写完后停留，让用户看清完整的字。
  static const Duration _holdDuration = Duration(milliseconds: 400);

  /// 资源加载的最长等待；插件 Future 卡住时也要放行，避免永久停留启动页。
  static const Duration _warmUpTimeout = Duration(seconds: 8);

  bool _ready = false;

  @override
  void initState() {
    super.initState();
    if (!widget.enabled) {
      _ready = true;
      return;
    }
    unawaited(_runStartup());
  }

  /// 资源加载与动画时序并行；失败或超时都放行，避免首屏出现占位或卡死。
  Future<void> _runStartup() async {
    final Future<void> warmUp = _warmUpSafely();
    await Future.wait<void>(<Future<void>>[
      Future<void>.delayed(_writeDuration + _holdDuration),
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
      duration: const Duration(milliseconds: 320),
      child: _ready
          ? widget.child
          : const SplashScreen(key: ValueKey<String>('splash-screen')),
    );
  }
}
