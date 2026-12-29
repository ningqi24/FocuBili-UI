import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'tokens.dart';

/// 玻璃材质的语义角色：决定模糊半径、染色与圆角。
enum AppGlassRole {
  /// 顶栏：细长条，使用顶栏模糊与染色。
  bar,

  /// 弹层：对话框与底部弹层，使用弹层模糊与染色。
  overlay,

  /// 卡片：仅用于关键卡片，使用卡片模糊与染色。
  card,
}

/// 统一玻璃容器：模糊、染色与发丝线全部来自语义 Token。
///
/// 业务代码不直接拼 BackdropFilter 与半透明色，而是按角色选择 [AppGlassRole]；
/// 系统开启「减弱透明度」（无障碍导航）时自动退化为不透明表面并关闭模糊。
class AppGlass extends StatelessWidget {
  /// 创建玻璃容器；[child] 是玻璃下方的内容。
  const AppGlass({
    super.key,
    required this.child,
    this.role = AppGlassRole.card,
    this.borderRadius,
    this.padding,
    this.blurSigma,
    this.tint,
    this.border,
    this.clipBehavior = Clip.antiAlias,
  });

  /// 玻璃内容。
  final Widget child;

  /// 玻璃角色；默认按卡片处理。
  final AppGlassRole role;

  /// 覆盖默认圆角；为空时按角色取语义圆角。
  final BorderRadius? borderRadius;

  /// 内容内边距。
  final EdgeInsetsGeometry? padding;

  /// 覆盖默认模糊半径；为空时按角色取语义玻璃令牌。
  final double? blurSigma;

  /// 覆盖默认染色；为空时按角色取语义玻璃令牌。
  final Color? tint;

  /// 覆盖默认发丝线；为空时使用语义玻璃发丝线。
  final Border? border;

  /// 裁剪方式；默认按圆角裁剪。
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    final AppSemanticTokens tokens = context.tokens;
    final AppSemanticGlass glass = tokens.glass;
    final BorderRadius radius =
        borderRadius ??
        switch (role) {
          AppGlassRole.bar => BorderRadius.zero,
          AppGlassRole.overlay => tokens.radii.panel,
          AppGlassRole.card => tokens.radii.card,
        };
    final double sigma =
        blurSigma ??
        switch (role) {
          AppGlassRole.bar => glass.barBlur,
          AppGlassRole.overlay => glass.overlayBlur,
          AppGlassRole.card => glass.cardBlur,
        };
    final Color baseTint =
        tint ??
        switch (role) {
          AppGlassRole.bar => glass.barTint,
          AppGlassRole.overlay => glass.overlayTint,
          AppGlassRole.card => glass.cardTint,
        };
    final Border effectiveBorder =
        border ?? Border.all(color: glass.hairline, width: glass.hairlineWidth);
    final bool reduceTransparency =
        MediaQuery.maybeOf(context)?.accessibleNavigation ?? false;
    final Color effectiveTint = reduceTransparency
        ? tokens.colors.surfaceCard
        : baseTint;
    final EdgeInsetsGeometry? contentPadding = padding;
    Widget content = DecoratedBox(
      decoration: BoxDecoration(
        color: effectiveTint,
        borderRadius: radius,
        border: effectiveBorder,
      ),
      child: contentPadding == null
          ? child
          : Padding(padding: contentPadding, child: child),
    );
    if (!reduceTransparency && sigma > 0) {
      content = BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: content,
      );
    }
    if (clipBehavior == Clip.none) {
      return content;
    }
    return ClipRRect(
      borderRadius: radius,
      clipBehavior: clipBehavior,
      child: content,
    );
  }
}

/// 玻璃对话框：圆角面板 + 弹层玻璃，替代默认不透明 `AlertDialog`。
class AppGlassDialog extends StatelessWidget {
  /// 创建玻璃对话框；[child] 是标题、正文与操作区。
  const AppGlassDialog({
    super.key,
    required this.child,
    this.insetPadding,
    this.borderRadius,
    this.padding,
  });

  /// 对话框内容。
  final Widget child;

  /// 覆盖默认外边距。
  final EdgeInsets? insetPadding;

  /// 覆盖默认圆角。
  final BorderRadius? borderRadius;

  /// 覆盖内容内边距。
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final AppSemanticTokens tokens = context.tokens;
    final BorderRadius radius = borderRadius ?? tokens.radii.panel;
    return Dialog(
      backgroundColor: AppPalette.transparent,
      surfaceTintColor: AppPalette.transparent,
      elevation: 0,
      insetPadding: insetPadding,
      shape: RoundedRectangleBorder(borderRadius: radius),
      clipBehavior: Clip.antiAlias,
      child: AppGlass(
        role: AppGlassRole.overlay,
        borderRadius: radius,
        padding: padding ?? const EdgeInsets.all(AppSpaceRaw.s24),
        child: child,
      ),
    );
  }
}

/// 玻璃确认弹窗内容：标题、正文与操作区。
///
/// 与 [showAppGlassDialog] 搭配使用，替代简单确认型的 `AlertDialog`；
/// 复杂输入型弹窗（表单、选择器）仍可保留 `AlertDialog`。
class AppGlassAlertDialog extends StatelessWidget {
  /// 创建玻璃确认弹窗内容。
  const AppGlassAlertDialog({
    super.key,
    required this.title,
    required this.content,
    required this.actions,
    this.icon,
    this.scrollable = false,
  });

  /// 弹窗标题。
  final String title;

  /// 弹窗正文。
  final String content;

  /// 标题上方的可选图标。
  final Widget? icon;

  /// 底部操作按钮。
  final List<Widget> actions;

  /// 正文较长时允许滚动，避免小屏溢出。
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Widget body = Text(content, style: theme.textTheme.bodyMedium);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (icon != null) ...[
            Center(child: icon),
            const SizedBox(height: 12),
          ],
          Text(title, style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          if (scrollable)
            Flexible(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight:
                      MediaQuery.sizeOf(context).height *
                      context.tokens.sizes.dialogScrollMaxHeightFactor,
                ),
                child: SingleChildScrollView(child: body),
              ),
            )
          else
            body,
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: actions,
          ),
        ],
      ),
    );
  }
}

/// 弹出玻璃对话框；未迁移的 `showDialog` 仍保持不透明兜底。
Future<T?> showAppGlassDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  Color? barrierColor,
  String? barrierLabel,
  bool useSafeArea = true,
  bool useRootNavigator = true,
  RouteSettings? routeSettings,
}) {
  final Color effectiveBarrierColor =
      barrierColor ?? context.tokens.colors.scrim;
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierColor: effectiveBarrierColor,
    barrierLabel: barrierLabel,
    useSafeArea: useSafeArea,
    useRootNavigator: useRootNavigator,
    routeSettings: routeSettings,
    builder: (BuildContext dialogContext) =>
        AppGlassDialog(child: builder(dialogContext)),
  );
}

/// 玻璃底部弹层：顶部大圆角 + 弹层玻璃，可自带拖拽手柄。
class AppGlassSheet extends StatelessWidget {
  /// 创建玻璃弹层；[child] 是弹层内容。
  const AppGlassSheet({
    super.key,
    required this.child,
    this.showDragHandle = true,
  });

  /// 弹层内容。
  final Widget child;

  /// 是否显示顶部拖拽手柄。
  final bool showDragHandle;

  @override
  Widget build(BuildContext context) {
    final AppSemanticTokens tokens = context.tokens;
    return AppGlass(
      role: AppGlassRole.overlay,
      borderRadius: tokens.radii.sheet,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (showDragHandle)
            Padding(
              padding: const EdgeInsets.only(
                top: AppSpaceRaw.s8,
                bottom: AppSpaceRaw.s4,
              ),
              child: Center(
                child: SizedBox(
                  width: AppSpaceRaw.s32 + AppSpaceRaw.s4,
                  height: AppSpaceRaw.s4,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: tokens.colors.borderStrong,
                      borderRadius: tokens.radii.pill,
                    ),
                  ),
                ),
              ),
            ),
          Flexible(child: child),
        ],
      ),
    );
  }
}

/// 弹出玻璃底部弹层；未迁移的 `showModalBottomSheet` 仍保持不透明兜底。
Future<T?> showAppGlassSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  bool useSafeArea = false,
  bool showDragHandle = true,
  bool isDismissible = true,
  bool enableDrag = true,
  Color? barrierColor,
  RouteSettings? routeSettings,
  BoxConstraints? constraints,
}) {
  final Color effectiveBarrierColor =
      barrierColor ?? context.tokens.colors.scrim;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useSafeArea: useSafeArea,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    backgroundColor: AppPalette.transparent,
    elevation: 0,
    barrierColor: effectiveBarrierColor,
    constraints: constraints,
    routeSettings: routeSettings,
    showDragHandle: false,
    builder: (BuildContext sheetContext) => AppGlassSheet(
      showDragHandle: showDragHandle,
      child: builder(sheetContext),
    ),
  );
}
