import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// 高斯模糊顶栏：完全透明，只把下方内容虚化，不压底色。
///
/// 与悬浮底栏保持一致的做法：模糊本身提供层次，不叠半透明色块。
/// 压色会让顶栏在纯色页面上看起来像一条「带底色的横条」，这也是之前
/// 夜间模式出现色块的原因。
///
/// 为了让标题在任意内容上都能读，文字下加一层极轻的柔光阴影，
/// 而不是给整条顶栏加底色。
class AppGlassAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// 创建模糊顶栏。
  const AppGlassAppBar({
    super.key,
    required this.title,
    this.actions,
    this.leading,
    this.blurSigma = 8,
    this.saturation = 1.6,
    this.height = kToolbarHeight,
  });

  /// 标题文字。
  final String title;

  /// 右侧操作区。
  final List<Widget>? actions;

  /// 左侧返回按钮；为空时不显示。
  final Widget? leading;

  /// 模糊强度；0 表示不模糊（也就等于没有顶栏背景）。
  final double blurSigma;

  /// 饱和度增益；略高于 1 能让模糊后的颜色不发灰，和底栏一致。
  final double saturation;

  /// 顶栏高度。
  final double height;

  @override
  Size get preferredSize => Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isLight = theme.brightness == Brightness.light;
    final bool reduceTransparency =
        MediaQuery.maybeOf(context)?.accessibleNavigation ?? false;
    // 透明顶栏在纯白/纯黑上方没问题，但在大面积亮色内容上滚动时标题会糊，
    // 所以给文字本身一层柔和阴影，而不是给整条顶栏压色。
    final Color shadowColor = (isLight ? Colors.white : Colors.black)
        .withValues(alpha: isLight ? 0.55 : 0.65);
    final TextStyle? titleStyle = theme.textTheme.titleLarge?.copyWith(
      fontSize: 20,
      fontWeight: FontWeight.w600,
      shadows: <Shadow>[Shadow(color: shadowColor, blurRadius: 8)],
    );
    final Widget content = SizedBox(
      height: height,
      child: Row(
        children: <Widget>[
          ?leading,
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                left: leading == null ? AppSpacing.lg : AppSpacing.xs,
              ),
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: titleStyle,
              ),
            ),
          ),
          ...?actions,
        ],
      ),
    );
    // 系统要求降低透明度时不模糊，此时需要一点底色保证可读。
    if (reduceTransparency) {
      final Color fallback = isLight
          ? theme.colorScheme.surface
          : const Color(0xFF121216);
      return ColoredBox(
        color: fallback,
        child: SafeArea(bottom: false, child: content),
      );
    }
    return RepaintBoundary(
      child: ClipRect(
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          // 完全不压色：只模糊。饱和度增强用 ColorFilter 叠加，
          // 效果与悬浮底栏的 saturation 参数一致。
          child: _SaturationBoost(
            amount: saturation,
            child: SafeArea(bottom: false, child: content),
          ),
        ),
      ),
    );
  }
}

/// 饱和度增益：用颜色矩阵提升 chroma，避免模糊后发灰。
class _SaturationBoost extends StatelessWidget {
  const _SaturationBoost({required this.amount, required this.child});

  final double amount;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (amount == 1.0) return child;
    // 标准饱和度矩阵：s 为增益，1 表示不变。
    final double s = amount;
    final double inv = 1 - s;
    const double lr = 0.2126;
    const double lg = 0.7152;
    const double lb = 0.0722;
    final List<double> matrix = <double>[
      inv * lr + s, inv * lg, inv * lb, 0, 0, //
      inv * lr, inv * lg + s, inv * lb, 0, 0, //
      inv * lr, inv * lg, inv * lb + s, 0, 0, //
      0, 0, 0, 1, 0, //
    ];
    return ColorFiltered(colorFilter: ColorFilter.matrix(matrix), child: child);
  }
}

/// 页面顶部留白：让内容从模糊顶栏下方开始，并随安全区调整。
class AppGlassAppBarInset extends StatelessWidget {
  /// 创建顶部留白。
  const AppGlassAppBarInset({super.key, this.height = kToolbarHeight});

  /// 与顶栏一致的高度。
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: height + MediaQuery.paddingOf(context).top);
  }
}
