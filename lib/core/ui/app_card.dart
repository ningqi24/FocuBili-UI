import 'package:flutter/material.dart';

import '../../theme/glass.dart';
import '../../theme/tokens.dart';

/// 卡片层级：三档语义变体（默认、抬升、玻璃）。
enum AppCardVariant {
  /// 默认档：贴合背景，仅发丝描边区分，不投影；用于列表内嵌内容。
  flat,

  /// 轻微抬升，保留双层阴影；默认选择。
  raised,

  /// 玻璃卡片：仅用于关键卡片，模糊、染色与发丝线来自语义令牌。
  glass,
}

/// 统一的卡片容器。
///
/// 替代散落的 `Card` 与手写 `Container(decoration:)`：圆角、内边距、
/// 描边与阴影都走设计令牌，页面只需要选择语义层级。
class AppCard extends StatelessWidget {
  /// 创建卡片；[child] 是内容，[padding] 默认使用内容型内边距。
  const AppCard({
    super.key,
    required this.child,
    this.variant = AppCardVariant.flat,
    this.padding,
    this.onTap,
    this.color,
    this.borderRadius,
  });

  /// 卡片内容。
  final Widget child;

  /// 视觉层级。
  final AppCardVariant variant;

  /// 内边距；为空时使用语义卡片内边距，传 `EdgeInsets.zero` 可让内容自己控制贴边。
  final EdgeInsetsGeometry? padding;

  /// 点击回调；为空时卡片不响应点击，也不显示水波纹。
  final VoidCallback? onTap;

  /// 覆盖默认表面色；为空时跟随主题。
  final Color? color;

  /// 覆盖默认圆角；用于特殊形状。
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final AppSemanticTokens tokens = context.tokens;
    final AppSemanticColors colors = tokens.colors;
    final BorderRadius radius = borderRadius ?? tokens.radii.card;
    final EdgeInsetsGeometry contentPadding = padding ?? tokens.spacing.card;
    final Widget content = Padding(padding: contentPadding, child: child);
    if (variant == AppCardVariant.glass) {
      return AppGlass(
        role: AppGlassRole.card,
        borderRadius: radius,
        tint: color,
        child: onTap == null
            ? content
            : Material(
                color: AppPalette.transparent,
                borderRadius: radius,
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onTap,
                  borderRadius: radius,
                  child: content,
                ),
              ),
      );
    }
    final Color background = color ?? colors.surfaceCard;
    // 发丝线统一走 borderSubtle；深色下阴影几乎不可见，用发丝描边维持层级。
    final Border border = Border.all(
      color: colors.borderSubtle,
      width: tokens.stroke.hairline,
    );
    final List<BoxShadow> shadow = switch (variant) {
      AppCardVariant.flat => const <BoxShadow>[],
      AppCardVariant.raised => tokens.shadows.card,
      AppCardVariant.glass => const <BoxShadow>[],
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: radius,
        border: border,
        boxShadow: shadow,
      ),
      child: onTap == null
          ? content
          : Material(
              color: AppPalette.transparent,
              borderRadius: radius,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                borderRadius: radius,
                child: content,
              ),
            ),
    );
  }
}
