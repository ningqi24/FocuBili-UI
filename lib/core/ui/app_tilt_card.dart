import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// 3D 倾斜：指针悬停时卡片朝指针方向轻微偏转，形成有厚度的错觉。
///
/// 只在有精确指针的设备上启用（桌面与平板外接鼠标）；触摸设备上悬停没有
/// 意义，直接原样返回，避免无谓的变换层。偏转上限 3 度，超过会显得像玩具。
class AppTiltCard extends StatefulWidget {
  /// 创建倾斜容器；[child] 会随指针位置旋转。
  const AppTiltCard({
    super.key,
    required this.child,
    this.maxTiltDegrees = 3,
    this.borderRadius,
  });

  /// 被包裹的内容。
  final Widget child;

  /// 最大偏转角度。
  final double maxTiltDegrees;

  /// 用于透视的圆角；为空时不做裁剪。
  final BorderRadius? borderRadius;

  @override
  State<AppTiltCard> createState() => _AppTiltCardState();
}

class _AppTiltCardState extends State<AppTiltCard> {
  Offset _normalized = Offset.zero;

  void _update(Offset localPosition, Size size) {
    if (size.isEmpty) return;
    // 归一化到 [-1, 1]，中心为 0。
    final double x = (localPosition.dx / size.width) * 2 - 1;
    final double y = (localPosition.dy / size.height) * 2 - 1;
    setState(() {
      _normalized = Offset(x.clamp(-1, 1), y.clamp(-1, 1));
    });
  }

  void _reset() {
    if (_normalized == Offset.zero) return;
    setState(() => _normalized = Offset.zero);
  }

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    // 触摸设备没有悬停，倾斜永远触发不了，直接跳过变换层。
    final bool hasPointer =
        MediaQuery.maybeOf(context)?.navigationMode ==
            NavigationMode.traditional ||
        _isDesktopPlatform();
    if (reduceMotion || !hasPointer) return widget.child;

    final double maxRadians = widget.maxTiltDegrees * math.pi / 180;
    // 绕 Y 轴随水平偏移转，绕 X 轴随垂直偏移反向转。
    final double rotY = _normalized.dx * maxRadians;
    final double rotX = -_normalized.dy * maxRadians;
    return MouseRegion(
      // 不显式写 PointerHoverEvent 类型：由 MouseRegion 的签名推断，
      // 少一个需要手动维护的 import。
      onHover: (event) {
        final RenderBox? box = context.findRenderObject() as RenderBox?;
        if (box == null || !box.hasSize) return;
        _update(event.localPosition, box.size);
      },
      onExit: (_) => _reset(),
      child: AnimatedContainer(
        duration: AppDuration.fast,
        curve: AppCurves.standard,
        transformAlignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.0012)
          ..rotateX(rotX)
          ..rotateY(rotY),
        child: widget.child,
      ),
    );
  }

  /// 桌面平台即使没有传统导航模式也支持悬停。
  static bool _isDesktopPlatform() {
    return switch (defaultTargetPlatform) {
      TargetPlatform.linux ||
      TargetPlatform.macOS ||
      TargetPlatform.windows => true,
      _ => false,
    };
  }
}
