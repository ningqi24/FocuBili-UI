import 'package:flutter/material.dart';

import 'tokens.dart';
import 'typography.dart';

/// 组件主题工厂：所有样式从语义 Token 推导，不在页面里重复写死。
abstract final class AppComponentThemes {
  static const Color _shadow = Color(0xFF1A1A20);
  static const Color _switchThumbSelected = Color(0xFFFFF8F2);

  /// 卡片：柔和双层投影代替 1px 描边，elevation 必须大于 0 才会绘制 shadowColor。
  static CardThemeData card(AppSemanticTokens tokens) {
    return CardThemeData(
      elevation: 3,
      color: tokens.colors.surfaceCard,
      shadowColor: _shadow.withValues(alpha: 0.16),
      shape: RoundedRectangleBorder(borderRadius: tokens.radii.card),
    );
  }

  /// 顶栏：透明 + 页面自身高斯模糊，避免纯色顶栏的硬分界。
  static AppBarTheme appBar(AppSemanticTokens tokens) {
    return AppBarTheme(
      systemOverlayStyle: AppSystemUi.overlayStyle(tokens.brightness),
      backgroundColor: AppPalette.transparent,
      surfaceTintColor: AppPalette.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        color: tokens.colors.textPrimary,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
      ),
    );
  }

  /// 对话框：保持不透明，避免弹层内容与下层页面叠在一起。
  static DialogThemeData dialog(AppSemanticTokens tokens) {
    return DialogThemeData(
      elevation: 0,
      backgroundColor: tokens.colors.surfaceCard,
      shape: RoundedRectangleBorder(borderRadius: tokens.radii.panel),
    );
  }

  /// 底部弹层：顶部大圆角。
  static BottomSheetThemeData bottomSheet(AppSemanticTokens tokens) {
    return BottomSheetThemeData(
      elevation: 0,
      backgroundColor: tokens.colors.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadiusRaw.panel),
        ),
      ),
    );
  }

  static ButtonStyle _buttonStyle({required EdgeInsets padding}) {
    return ButtonStyle(
      minimumSize: const WidgetStatePropertyAll<Size>(Size(0, 44)),
      elevation: const WidgetStatePropertyAll<double>(0),
      padding: WidgetStatePropertyAll<EdgeInsets>(padding),
      shape: const WidgetStatePropertyAll<OutlinedBorder>(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadiusRaw.md)),
        ),
      ),
      textStyle: const WidgetStatePropertyAll<TextStyle>(AppTypography.button),
    );
  }

  /// 填充按钮：主操作。
  static FilledButtonThemeData filledButton() {
    return FilledButtonThemeData(
      style: _buttonStyle(
        padding: const EdgeInsets.symmetric(horizontal: AppSpaceRaw.s20),
      ),
    );
  }

  /// 提升按钮：次操作。
  static ElevatedButtonThemeData elevatedButton() {
    return ElevatedButtonThemeData(
      style: _buttonStyle(
        padding: const EdgeInsets.symmetric(horizontal: AppSpaceRaw.s20),
      ),
    );
  }

  /// 描边按钮：需要可见轮廓的次要操作。
  static OutlinedButtonThemeData outlinedButton(AppSemanticTokens tokens) {
    final ButtonStyle base = _buttonStyle(
      padding: const EdgeInsets.symmetric(horizontal: AppSpaceRaw.s20),
    );
    return OutlinedButtonThemeData(
      style: base.copyWith(
        side: WidgetStatePropertyAll<BorderSide>(
          BorderSide(color: tokens.colors.borderSubtle),
        ),
      ),
    );
  }

  /// 文字按钮：弱化操作。
  static TextButtonThemeData textButton() {
    return TextButtonThemeData(
      style: _buttonStyle(
        padding: const EdgeInsets.symmetric(horizontal: AppSpaceRaw.s16),
      ),
    );
  }

  /// 输入框：凹槽填充 + 无边框，聚焦时用强调色 2px 描边。
  static InputDecorationThemeData input(
    AppSemanticTokens tokens,
    ColorScheme colors,
  ) {
    final OutlineInputBorder base = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadiusRaw.md),
      borderSide: BorderSide.none,
    );
    return InputDecorationThemeData(
      filled: true,
      fillColor: tokens.colors.surfaceSunken,
      hintStyle: TextStyle(color: tokens.colors.textSecondary, fontSize: 14),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpaceRaw.s16,
        vertical: AppSpaceRaw.s12,
      ),
      border: base,
      enabledBorder: base,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadiusRaw.md),
        borderSide: BorderSide(color: colors.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadiusRaw.md),
        borderSide: BorderSide(color: colors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadiusRaw.md),
        borderSide: BorderSide(color: colors.error, width: 2),
      ),
    );
  }

  /// Chip：显式给标签颜色，避免不同 Flutter 版本兜底不一致导致白字。
  static ChipThemeData chip(AppSemanticTokens tokens) {
    return ChipThemeData(
      elevation: 0,
      pressElevation: 0,
      backgroundColor: tokens.colors.surfaceSunken,
      selectedColor: tokens.colors.accentContainer,
      side: BorderSide(color: tokens.colors.borderSubtle),
      shape: RoundedRectangleBorder(borderRadius: tokens.radii.chip),
      labelStyle: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: tokens.colors.textPrimary,
      ),
      secondaryLabelStyle: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: tokens.colors.textOnAccentContainer,
      ),
      checkmarkColor: tokens.colors.textOnAccentContainer,
    );
  }

  /// 底部导航：药丸形选中指示器。
  static NavigationBarThemeData navigationBar(AppSemanticTokens tokens) {
    return NavigationBarThemeData(
      height: 72,
      backgroundColor: tokens.colors.surfaceCard,
      indicatorColor: tokens.colors.accentContainer,
      elevation: 0,
      indicatorShape: const StadiumBorder(),
      iconTheme: WidgetStateProperty.resolveWith<IconThemeData>((states) {
        if (states.contains(WidgetState.selected)) {
          return IconThemeData(color: tokens.colors.onAccentContainer);
        }
        return IconThemeData(color: tokens.colors.textSecondary);
      }),
    );
  }

  /// 开关：任意强调色下都使用柔白圆圈而非黑色前景。
  static SwitchThemeData switchTheme(AppSemanticTokens tokens) {
    return SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith<Color>((states) {
        if (states.contains(WidgetState.disabled)) {
          return tokens.colors.textPrimary.withValues(alpha: 0.38);
        }
        return states.contains(WidgetState.selected)
            ? _switchThumbSelected
            : tokens.colors.textSecondary;
      }),
    );
  }
}
