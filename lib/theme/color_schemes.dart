import 'package:flutter/material.dart';

import 'accents.dart';
import 'tokens.dart';

/// 手写 Material ColorScheme：中性阶固定，强调色来自 [AppAccentColors]。
///
/// 配色全部手写，不经由种子色自动推导：自动推导会改变中性阶与容器色的色相，
/// 也与「Quiet Focus 静谧专注」的固定纸面/墨色规范冲突。
abstract final class AppColorSchemes {
  static const Color _ink = Color(0xFF1A1A20);
  static const Color _paper = Color(0xFFFAFAF8);
  static const Color _white = Color(0xFFFFFFFF);
  static const Color _sunken = Color(0xFFF1F0EC);
  static const Color _rule = Color(0xFFE4E3DE);
  static const Color _muted = Color(0xFF6E6E78);
  static const Color _inkDark = Color(0xFFEDEDF2);
  static const Color _backgroundDark = Color(0xFF121216);
  static const Color _surfaceDark = Color(0xFF1C1C22);
  static const Color _sunkenDark = Color(0xFF232329);
  static const Color _ruleDark = Color(0xFF2E2E36);
  static const Color _mutedDark = Color(0xFF9B9BA5);
  static const Color _errorLight = Color(0xFFA8443C);
  static const Color _errorDark = Color(0xFFC9736B);

  static Color _on(Color color) =>
      color.computeLuminance() > 0.179 ? AppPalette.black : _white;

  static Color _blend(Color a, Color b, double t) => Color.lerp(a, b, t)!;

  /// 浅色方案：纸面背景、白卡片、固定中性阶。
  static ColorScheme light(AppAccentColors accent) {
    final Color primary = accent.lightPrimary;
    final Color secondary = _blend(primary, _ink, 0.35);
    final Color tertiary = _blend(primary, _ink, 0.55);
    final Color secondaryContainer = _blend(primary, _white, 0.82);
    final Color tertiaryContainer = _blend(tertiary, _white, 0.82);
    final Color errorContainer = _blend(_errorLight, _white, 0.82);
    return ColorScheme(
      brightness: Brightness.light,
      primary: primary,
      onPrimary: accent.lightOnPrimary,
      primaryContainer: accent.lightContainer,
      onPrimaryContainer: accent.lightOnContainer,
      primaryFixed: accent.lightContainer,
      primaryFixedDim: _blend(primary, _white, 0.25),
      onPrimaryFixed: accent.lightOnContainer,
      onPrimaryFixedVariant: accent.lightOnContainer,
      secondary: secondary,
      onSecondary: _on(secondary),
      secondaryContainer: secondaryContainer,
      onSecondaryContainer: _blend(secondary, _ink, 0.55),
      secondaryFixed: secondaryContainer,
      secondaryFixedDim: _blend(secondary, _white, 0.25),
      onSecondaryFixed: _blend(secondary, _ink, 0.55),
      onSecondaryFixedVariant: _blend(secondary, _ink, 0.55),
      tertiary: tertiary,
      onTertiary: _on(tertiary),
      tertiaryContainer: tertiaryContainer,
      onTertiaryContainer: _blend(tertiary, _ink, 0.55),
      tertiaryFixed: tertiaryContainer,
      tertiaryFixedDim: _blend(tertiary, _white, 0.25),
      onTertiaryFixed: _blend(tertiary, _ink, 0.55),
      onTertiaryFixedVariant: _blend(tertiary, _ink, 0.55),
      error: _errorLight,
      onError: _white,
      errorContainer: errorContainer,
      onErrorContainer: _blend(_errorLight, _ink, 0.55),
      surface: _white,
      onSurface: _ink,
      surfaceDim: _paper,
      surfaceBright: _white,
      surfaceContainerLowest: _white,
      surfaceContainerLow: _paper,
      surfaceContainer: _blend(_paper, _sunken, 0.5),
      surfaceContainerHigh: _sunken,
      surfaceContainerHighest: _blend(_sunken, _rule, 0.5),
      onSurfaceVariant: _muted,
      outline: _blend(_rule, _muted, 0.5),
      outlineVariant: _rule,
      shadow: AppPalette.black,
      scrim: AppPalette.black,
      inverseSurface: _ink,
      onInverseSurface: _paper,
      inversePrimary: accent.darkPrimary,
      surfaceTint: primary,
    );
  }

  /// 深色方案：深纸面背景、抬升表面、固定中性阶。
  static ColorScheme dark(AppAccentColors accent) {
    final Color primary = accent.darkPrimary;
    final Color secondary = _blend(primary, _inkDark, 0.35);
    final Color tertiary = _blend(primary, _inkDark, 0.55);
    final Color secondaryContainer = _blend(primary, _surfaceDark, 0.7);
    final Color tertiaryContainer = _blend(tertiary, _surfaceDark, 0.7);
    final Color errorContainer = _blend(_errorDark, _surfaceDark, 0.7);
    return ColorScheme(
      brightness: Brightness.dark,
      primary: primary,
      onPrimary: accent.darkOnPrimary,
      primaryContainer: accent.darkContainer,
      onPrimaryContainer: accent.darkOnContainer,
      primaryFixed: accent.darkContainer,
      primaryFixedDim: _blend(primary, _surfaceDark, 0.25),
      onPrimaryFixed: accent.darkOnContainer,
      onPrimaryFixedVariant: accent.darkOnContainer,
      secondary: secondary,
      onSecondary: _on(secondary),
      secondaryContainer: secondaryContainer,
      onSecondaryContainer: _blend(secondary, _inkDark, 0.55),
      secondaryFixed: secondaryContainer,
      secondaryFixedDim: _blend(secondary, _surfaceDark, 0.25),
      onSecondaryFixed: _blend(secondary, _inkDark, 0.55),
      onSecondaryFixedVariant: _blend(secondary, _inkDark, 0.55),
      tertiary: tertiary,
      onTertiary: _on(tertiary),
      tertiaryContainer: tertiaryContainer,
      onTertiaryContainer: _blend(tertiary, _inkDark, 0.55),
      tertiaryFixed: tertiaryContainer,
      tertiaryFixedDim: _blend(tertiary, _surfaceDark, 0.25),
      onTertiaryFixed: _blend(tertiary, _inkDark, 0.55),
      onTertiaryFixedVariant: _blend(tertiary, _inkDark, 0.55),
      error: _errorDark,
      onError: Color(0xFF2A1210),
      errorContainer: errorContainer,
      onErrorContainer: _blend(_errorDark, _inkDark, 0.55),
      surface: _surfaceDark,
      onSurface: _inkDark,
      surfaceDim: _backgroundDark,
      surfaceBright: _blend(_surfaceDark, _inkDark, 0.12),
      surfaceContainerLowest: _backgroundDark,
      surfaceContainerLow: _surfaceDark,
      surfaceContainer: _blend(_surfaceDark, _sunkenDark, 0.5),
      surfaceContainerHigh: _sunkenDark,
      surfaceContainerHighest: _blend(_sunkenDark, _ruleDark, 0.5),
      onSurfaceVariant: _mutedDark,
      outline: _blend(_ruleDark, _mutedDark, 0.5),
      outlineVariant: _ruleDark,
      shadow: AppPalette.black,
      scrim: AppPalette.black,
      inverseSurface: _inkDark,
      onInverseSurface: _surfaceDark,
      inversePrimary: accent.lightPrimary,
      surfaceTint: primary,
    );
  }
}
