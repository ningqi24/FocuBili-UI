import 'package:flutter/material.dart';

/// 应用默认的主题强调色：B站粉。
const int defaultThemeSeedColorValue = 0xFFFB7299;

/// 国庆红的持久化色值，与设置页色块使用同一个常量。
const int nationalDayRedValue = 0xFFCE2D35;

/// 国庆红的原始主题色，同时用于识别首页的节日装饰。
const Color nationalDayRed = Color(nationalDayRedValue);

/// 一个强调色在明暗主题下的主色与容器色组合。
///
/// 品牌粉是手写精确令牌；其它种子色由 [resolve] 按可访问性算法推导，
/// 保证主色在对应背景上达到 4.5 对比度。
@immutable
class AppAccentColors {
  const AppAccentColors({
    required this.lightPrimary,
    required this.lightOnPrimary,
    required this.lightContainer,
    required this.lightOnContainer,
    required this.darkPrimary,
    required this.darkOnPrimary,
    required this.darkContainer,
    required this.darkOnContainer,
  });

  final Color lightPrimary;
  final Color lightOnPrimary;
  final Color lightContainer;
  final Color lightOnContainer;
  final Color darkPrimary;
  final Color darkOnPrimary;
  final Color darkContainer;
  final Color darkOnContainer;

  static const Color _white = Color(0xFFFFFFFF);
  static const Color _black = Color(0xFF000000);
  static const Color _surfaceDark = Color(0xFF1C1C22);

  /// 默认品牌粉：手写精确令牌，不经由算法推导。
  static const AppAccentColors brand = AppAccentColors(
    lightPrimary: Color(defaultThemeSeedColorValue),
    lightOnPrimary: _white,
    lightContainer: Color(0xFFFDE3EB),
    lightOnContainer: Color(0xFF6A1B33),
    darkPrimary: Color(0xFFFFB3C8),
    darkOnPrimary: Color(0xFF3A0A1A),
    darkContainer: Color(0xFF5E2237),
    darkOnContainer: Color(0xFFFFD9E4),
  );

  /// 根据用户选择的种子色推导明暗主色与容器色；品牌粉直接返回手写令牌。
  static AppAccentColors resolve(Color seed) {
    if (seed.toARGB32() == defaultThemeSeedColorValue) {
      return brand;
    }
    final Color lightPrimary = ensureContrast(seed, _white, Brightness.light);
    final Color darkPrimary = ensureContrast(
      seed,
      _surfaceDark,
      Brightness.dark,
    );
    final Color lightContainer = Color.lerp(seed, _white, 0.86)!;
    final Color darkContainer = Color.lerp(seed, _surfaceDark, 0.68)!;
    return AppAccentColors(
      lightPrimary: lightPrimary,
      lightOnPrimary: lightPrimary.computeLuminance() > 0.179 ? _black : _white,
      lightContainer: lightContainer,
      lightOnContainer: ensureContrast(seed, lightContainer, Brightness.light),
      darkPrimary: darkPrimary,
      darkOnPrimary: darkPrimary.computeLuminance() > 0.179 ? _black : _white,
      darkContainer: darkContainer,
      darkOnContainer: ensureContrast(seed, darkContainer, Brightness.dark),
    );
  }

  /// 保留种子的色相与饱和度，逐步向目标色靠拢直到与背景达到 4.5 对比度。
  static Color ensureContrast(
    Color seed,
    Color surface,
    Brightness brightness,
  ) {
    final Color target = brightness == Brightness.dark ? _white : _black;
    final double background = surface.computeLuminance();
    for (int step = 0; step <= 20; step++) {
      final Color candidate = Color.lerp(seed, target, step / 20)!;
      final double luminance = candidate.computeLuminance();
      final double contrast = luminance > background
          ? (luminance + 0.05) / (background + 0.05)
          : (background + 0.05) / (luminance + 0.05);
      if (contrast >= 4.5) {
        return candidate;
      }
    }
    return target;
  }

  /// 在主题切换动画中平滑过渡强调色。
  static AppAccentColors lerp(AppAccentColors a, AppAccentColors b, double t) {
    return AppAccentColors(
      lightPrimary: Color.lerp(a.lightPrimary, b.lightPrimary, t)!,
      lightOnPrimary: Color.lerp(a.lightOnPrimary, b.lightOnPrimary, t)!,
      lightContainer: Color.lerp(a.lightContainer, b.lightContainer, t)!,
      lightOnContainer: Color.lerp(a.lightOnContainer, b.lightOnContainer, t)!,
      darkPrimary: Color.lerp(a.darkPrimary, b.darkPrimary, t)!,
      darkOnPrimary: Color.lerp(a.darkOnPrimary, b.darkOnPrimary, t)!,
      darkContainer: Color.lerp(a.darkContainer, b.darkContainer, t)!,
      darkOnContainer: Color.lerp(a.darkOnContainer, b.darkOnContainer, t)!,
    );
  }
}

/// 可选择的主题强调色预设，供设置页以色块形式展示。
///
/// 顺序与设置页现有展示保持一致，后续个性化页面迁移时可直接读取。
abstract final class AppAccentPresets {
  static const List<(String, int)> all = <(String, int)>[
    ('B站粉', defaultThemeSeedColorValue),
    ('静谧蓝', 0xFF2B57C4),
    ('松绿', 0xFF3E6E63),
    ('陶土', 0xFF8C5A45),
    ('暮紫', 0xFF6A5E96),
    ('石墨', 0xFF47474E),
    ('国庆红', nationalDayRedValue),
    ('焦点蓝', 0xFF1677FF),
    ('玫红', 0xFFC2188B),
    ('珊瑚橙', 0xFFFF7043),
    ('翠绿', 0xFF00A870),
    ('湖蓝', 0xFF00B8D4),
    ('薰衣草紫', 0xFF7C4DFF),
  ];
}
