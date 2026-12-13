import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// 高斯模糊顶栏：完全透明，只把下方内容虚化，不压底色。
///
/// 关键实现细节：底层必须是真正的 [AppBar]，而不是自己用 Row + SafeArea 拼一个。
/// AppBar 会把状态栏高度算进 [preferredSize]，并据此给标题预留位置；
/// 自己拼的版本只能在 build 里读到 MediaQuery，但 preferredSize 是常量，
/// 两者对不上就会把内容裁掉（表现为「顶栏看起来没变」）。
///
/// 模糊放在 [AppBar.flexibleSpace]：那一层铺满整个 AppBar 背景区域，
/// 正好覆盖状态栏与标题栏，且不参与布局。
class AppGlassAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// 创建模糊顶栏。
  const AppGlassAppBar({
    super.key,
    required this.title,
    this.actions,
    this.leading,
    this.blurSigma = 10,
  });

  /// 标题文字。
  final String title;

  /// 右侧操作区。
  final List<Widget>? actions;

  /// 左侧按钮；为空时交给 AppBar 自动决定（有上级路由时是返回箭头）。
  final Widget? leading;

  /// 模糊强度；12 左右接近 iOS 导航栏的雾化程度。
  final double blurSigma;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final bool reduceTransparency =
        MediaQuery.maybeOf(context)?.accessibleNavigation ?? false;
    // 系统要求降低透明度时不模糊，直接交给 AppBar 用默认底色。
    if (reduceTransparency) {
      return AppBar(title: Text(title), actions: actions, leading: leading);
    }
    return AppBar(
      title: Text(title),
      actions: actions,
      leading: leading,
      // 完全透明：让下方极光与卡片透上来。
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      // flexibleSpace 铺满整个 AppBar 背景（含状态栏），在这里做模糊。
      flexibleSpace: RepaintBoundary(
        child: ClipRect(
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
            child: const SizedBox.expand(),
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
