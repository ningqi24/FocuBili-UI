import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// 按钮语义：决定视觉重量，而不是逐个传颜色。
enum AppButtonVariant {
  /// 主操作：实心强调色。
  filled,

  /// 次操作：低饱和底色，不抢主按钮。
  tonal,

  /// 弱操作：仅描边。
  outlined,

  /// 纯文字操作。
  text,
}

/// 统一按钮：保留 Material 行为，只统一尺寸、圆角与文字。
///
/// 高度固定 44 以满足可点击区域下限，圆角走 [AppRadius.md]。
class AppButton extends StatelessWidget {
  /// 创建按钮；[onPressed] 为空时自动进入禁用态。
  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = AppButtonVariant.filled,
    this.icon,
    this.expand = false,
  });

  /// 按钮文案。
  final String label;

  /// 点击回调；为空表示禁用。
  final VoidCallback? onPressed;

  /// 视觉语义。
  final AppButtonVariant variant;

  /// 可选前置图标。
  final IconData? icon;

  /// 是否撑满可用宽度。
  final bool expand;

  /// 可点击区域下限，同时保证视觉高度一致。
  static const double _height = 44;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = AppRadius.mdAll;
    final TextStyle? textStyle = const TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.1,
    );
    final Size minimum = Size(expand ? double.infinity : 0, _height);
    final EdgeInsets padding = const EdgeInsets.symmetric(
      horizontal: AppSpacing.lg,
    );
    final IconData? glyph = icon;
    final Widget child = glyph == null
        ? Text(label)
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(glyph, size: 18),
              const SizedBox(width: AppSpacing.sm),
              Text(label),
            ],
          );
    final Widget button = switch (variant) {
      AppButtonVariant.filled => FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          minimumSize: minimum,
          padding: padding,
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: textStyle,
        ),
        child: child,
      ),
      AppButtonVariant.tonal => FilledButton.tonal(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          minimumSize: minimum,
          padding: padding,
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: textStyle,
        ),
        child: child,
      ),
      AppButtonVariant.outlined => OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: minimum,
          padding: padding,
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: textStyle,
        ),
        child: child,
      ),
      AppButtonVariant.text => TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          minimumSize: minimum,
          padding: padding,
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: textStyle,
        ),
        child: child,
      ),
    };
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}
