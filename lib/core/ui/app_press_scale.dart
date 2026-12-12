import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// 按压缩放：按下时轻微缩小，松开回弹，给触觉反馈一个视觉对应。
///
/// 幅度刻意压到 0.97，只在卡片这类大面上使用；小控件缩放会显得廉价。
/// 系统开启「减弱动态」时不缩放，只保留水波纹。
class AppPressScale extends StatefulWidget {
  /// 创建按压反馈容器；[onTap] 为空时只做视觉反馈。
  const AppPressScale({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.97,
    this.borderRadius,
  });

  /// 被包裹的内容。
  final Widget child;

  /// 点击回调。
  final VoidCallback? onTap;

  /// 按下时的缩放比例；1 表示不缩放。
  final double scale;

  /// 水波纹裁剪圆角；为空时按内容自身形状。
  final BorderRadius? borderRadius;

  @override
  State<AppPressScale> createState() => _AppPressScaleState();
}

class _AppPressScaleState extends State<AppPressScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final double target = _pressed && !reduceMotion ? widget.scale : 1.0;
    final Widget content = AnimatedScale(
      scale: target,
      duration: AppDuration.fast,
      curve: AppCurves.standard,
      child: widget.child,
    );
    if (widget.onTap == null) {
      return GestureDetector(
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        child: content,
      );
    }
    return Material(
      color: Colors.transparent,
      borderRadius: widget.borderRadius,
      clipBehavior: widget.borderRadius == null ? Clip.none : Clip.antiAlias,
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: widget.borderRadius,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        child: content,
      ),
    );
  }
}
