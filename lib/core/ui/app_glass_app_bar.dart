import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/tokens.dart';

/// 高斯模糊顶栏（叠加式）。
///
/// 为什么不用 Scaffold.appBar + flexibleSpace 做模糊：
/// Scaffold 先画 body、再画 appBar，而 [BackdropFilter] 只能采样**自己下方
/// 已经绘制**的内容。把模糊放进 appBar 内部时，它下方还没有 body 的像素，
/// 采出来是空的 —— 表现就是「顶栏看起来完全没变」。
///
/// 因此这里提供叠加式布局：body 与顶栏都放进同一个 [Stack]，顶栏在后面绘制，
/// 模糊就能真实采集到滚动上来的内容。
class AppGlassScaffold extends StatelessWidget {
  /// 创建叠加式玻璃顶栏页面。
  const AppGlassScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions,
    this.leading,
    this.blurSigma,
  });

  /// 标题文字。
  final String title;

  /// 页面主体；它会铺满整个屏幕，滚动内容会从顶栏下方穿过。
  final Widget body;

  /// 右侧操作区。
  final List<Widget>? actions;

  /// 左侧按钮。
  final Widget? leading;

  /// 模糊强度；为空时使用语义玻璃令牌的顶栏模糊半径。
  final double? blurSigma;

  @override
  Widget build(BuildContext context) {
    final AppSemanticTokens tokens = context.tokens;
    final double sigma = blurSigma ?? tokens.glass.barBlur;
    final bool reduceTransparency =
        MediaQuery.maybeOf(context)?.accessibleNavigation ?? false;
    final double topInset = MediaQuery.paddingOf(context).top;
    // 极轻的一层 scrim：只够把最亮/最暗内容压平一点，让标题始终可读。
    // 不能给太高的不透明度 —— 一旦盖住下方内容，顶栏就退化成纯色条，
    // 模糊也就白做了（这正是上一版看起来「回到纯色顶栏」的原因）。
    final Color scrim = tokens.glass.barTint;
    return Scaffold(
      // 背景铺满，包括状态栏后面，避免状态栏区域漏出 Scaffold 底色。
      body: Stack(
        children: <Widget>[
          // body 自己负责顶部留白（用 AppGlassScaffold.barInset），
          // 这样内容能滚到顶栏下方，被模糊柔化。
          Positioned.fill(child: body),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: RepaintBoundary(
              child: AnnotatedRegion<SystemUiOverlayStyle>(
                // 与 appBarTheme.systemOverlayStyle 同源（AppSystemUi），
                // 滚动时顶栏不重建该区域，状态栏图标亮度保持稳定。
                value: AppSystemUi.overlayStyle(tokens.brightness),
                child: ClipRect(
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(
                      sigmaX: reduceTransparency ? 0 : sigma,
                      sigmaY: reduceTransparency ? 0 : sigma,
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: reduceTransparency
                            ? (tokens.brightness == Brightness.light
                                  ? tokens.colors.surfaceCard
                                  : tokens.colors.surfaceCanvas)
                            : scrim,
                      ),
                      child: _bar(context, topInset),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 顶栏内容：状态栏留白 + 标题栏。
  Widget _bar(BuildContext context, double topInset) {
    final AppSemanticTokens tokens = context.tokens;
    return Padding(
      padding: EdgeInsets.only(top: topInset),
      child: SizedBox(
        height: kToolbarHeight,
        child: Row(
          children: <Widget>[
            ?leading,
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(left: leading == null ? 16 : 4),
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontSize: tokens.sizes.barTitle,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            ...?actions,
          ],
        ),
      ),
    );
  }

  /// 页面内容顶部应预留的高度：状态栏 + 标题栏。
  static double barInset(BuildContext context) {
    return MediaQuery.paddingOf(context).top + kToolbarHeight;
  }
}

/// 兼容旧调用：保留同名组件，内部改用叠加式实现所需的尺寸常量。
class AppGlassAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// 创建顶栏占位（仅在需要 Scaffold.appBar 语义时使用）。
  const AppGlassAppBar({
    super.key,
    required this.title,
    this.actions,
    this.leading,
  });

  /// 标题文字。
  final String title;

  /// 右侧操作区。
  final List<Widget>? actions;

  /// 左侧按钮。
  final Widget? leading;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(title: Text(title), actions: actions, leading: leading);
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
