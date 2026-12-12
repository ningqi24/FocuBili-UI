import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// 高斯模糊顶栏：内容滚动到其下方时被柔化，形成玻璃质感的层次。
///
/// 用 [BackdropFilter] 采样背后内容；[blurSigma] 控制强度，8 左右接近
/// iOS 的导航栏观感。为控制开销，模糊层限制在顶栏高度内并加
/// [RepaintBoundary]，滚动时只重绘这一条。
class AppGlassAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// 创建模糊顶栏。
  const AppGlassAppBar({
    super.key,
    required this.title,
    this.actions,
    this.leading,
    this.blurSigma = 8,
    this.height = kToolbarHeight,
  });

  /// 标题文字。
  final String title;

  /// 右侧操作区。
  final List<Widget>? actions;

  /// 左侧返回按钮；为空时不显示。
  final Widget? leading;

  /// 模糊强度；0 表示只加半透明底色不模糊。
  final double blurSigma;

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
    // 顶栏底色只给一点点：主要靠模糊把下方内容推开，而不是靠色块遮住。
    final Color tint =
        (isLight ? theme.colorScheme.surface : const Color(0xFF121216))
            .withValues(alpha: isLight ? 0.72 : 0.62);
    final double sigma = reduceTransparency ? 0 : blurSigma;
    final Widget content = SizedBox(
      height: height,
      child: Row(
        children: <Widget>[
          if (leading != null) leading!,
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                left: leading == null ? AppSpacing.lg : AppSpacing.xs,
              ),
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          if (actions != null) ...actions!,
        ],
      ),
    );
    return RepaintBoundary(
      child: ClipRect(
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
          child: DecoratedBox(
            decoration: BoxDecoration(color: tint),
            child: SafeArea(bottom: false, child: content),
          ),
        ),
      ),
    );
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
