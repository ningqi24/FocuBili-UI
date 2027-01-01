import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import '../ui/app_aurora_background.dart';

/// 在国庆红首页的空白处点缀五颗小五角星，适配手机和桌面背景。
class HomeThemeBackground extends StatelessWidget {
  /// 接收首页内容，装饰层不占用布局或点击区域。
  const HomeThemeBackground({super.key, required this.child});

  final Widget child;

  /// 仅为国庆红绘制淡金色星星，其他主题继续展示原有首页。
  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppSemanticColors colors = context.tokens.colors;
    final bool decorated =
        theme.extension<AppThemeAccent>()?.isNationalDay ?? false;
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        // 极淡的竖向渐变：纯色背景会让卡片显得"贴"在平面上，
        // 一点明度差就能让页面有前后关系。幅度刻意压到几乎察觉不到。
        Positioned.fill(
          child: ExcludeSemantics(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[
                      colors.homeGradientTop,
                      colors.homeGradientBottom,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        // 极光氛围：三团跟随主题色的柔光缓慢漂移，让背景不是死的。
        // 放在渐变之上、内容之下，不参与点击也不进入语义树。
        const Positioned.fill(
          child: ExcludeSemantics(
            child: IgnorePointer(
              child: AppAuroraBackground(child: SizedBox.shrink()),
            ),
          ),
        ),
        if (decorated)
          Positioned.fill(
            child: ExcludeSemantics(
              child: IgnorePointer(
                child: Stack(
                  children: <Widget>[
                    _buildStar(0.10, 0.18, 16, colors.festivalStar),
                    _buildStar(0.86, 0.27, 22, colors.festivalStar),
                    _buildStar(0.15, 0.68, 12, colors.festivalStar),
                    _buildStar(0.91, 0.77, 16, colors.festivalStar),
                    _buildStar(0.63, 0.91, 13, colors.festivalStar),
                  ],
                ),
              ),
            ),
          ),
        child,
      ],
    );
  }

  /// 按背景宽高的相对位置放置五角星，避免屏幕尺寸变化时挤到中心文字。
  Widget _buildStar(double x, double y, double size, Color color) {
    return Align(
      alignment: FractionalOffset(x, y),
      child: Icon(Icons.star_rounded, size: size, color: color),
    );
  }
}
