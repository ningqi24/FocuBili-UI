import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// 卡片层级：对应三档视觉重量。
enum AppCardVariant {
  /// 贴合背景，仅描边区分，用于列表内嵌内容。
  flat,

  /// 轻微抬升，默认选择。
  raised,

  /// 明显悬浮，用于主视觉与弹层内容。
  floating,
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
    this.variant = AppCardVariant.raised,
    this.padding = AppSpacing.cardContent,
    this.onTap,
    this.color,
    this.borderRadius,
  });

  /// 卡片内容。
  final Widget child;

  /// 视觉层级。
  final AppCardVariant variant;

  /// 内边距；传 `EdgeInsets.zero` 可让内容自己控制贴边。
  final EdgeInsetsGeometry padding;

  /// 点击回调；为空时卡片不响应点击，也不显示水波纹。
  final VoidCallback? onTap;

  /// 覆盖默认表面色；为空时跟随主题。
  final Color? color;

  /// 覆盖默认圆角；用于特殊形状。
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isLight = theme.brightness == Brightness.light;
    final BorderRadius radius = borderRadius ?? AppRadius.cardAll;
    final Color background =
        color ??
        (isLight ? theme.colorScheme.surface : const Color(0xFF1C1C22));
    // 深色模式阴影几乎不可见，改用更亮的描边维持层级感。
    final Border? border = switch (variant) {
      AppCardVariant.flat => Border.all(
        color: theme.dividerColor.withValues(alpha: isLight ? 1 : 0.9),
      ),
      AppCardVariant.raised =>
        isLight
            ? Border.all(color: theme.dividerColor.withValues(alpha: 0.6))
            : Border.all(color: Colors.white.withValues(alpha: 0.06)),
      AppCardVariant.floating =>
        isLight
            ? null
            : Border.all(color: Colors.white.withValues(alpha: 0.08)),
    };
    final List<BoxShadow> shadow = switch (variant) {
      AppCardVariant.flat => AppElevation.flat(theme.brightness),
      AppCardVariant.raised => AppElevation.raised(theme.brightness),
      AppCardVariant.floating => AppElevation.floating(theme.brightness),
    };
    final Widget content = Padding(padding: padding, child: child);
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
              color: Colors.transparent,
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
