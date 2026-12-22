import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'accents.dart';
import 'color_schemes.dart';
import 'component_themes.dart';
import 'tokens.dart';
import 'typography.dart';

/// 集中保存应用主题，避免每个页面重复定义颜色和控件样式。
///
/// 视觉遵循“Quiet Focus 静谧专注”设计规范：中性阶固定，默认强调色为 B站粉，
/// 只有用户主动选择时才允许切换为其它低饱和强调色。
abstract final class AppTheme {
  /// 国庆红的持久化色值，与设置页色块使用同一个常量。
  static const int nationalDayRedValue = 0xFFCE2D35;

  /// 国庆红的原始主题色，同时用于识别首页的节日装饰。
  static const Color nationalDayRed = Color(nationalDayRedValue);

  /// 圆角令牌：单一数据源在 [AppRadiusRaw]，这里保留旧名以免调用点改动。
  static const double radiusCard = AppRadiusRaw.card;
  static const double radiusPanel = AppRadiusRaw.panel;
  static const double radiusControl = AppRadiusRaw.md;

  /// 卡片柔和双层投影：近层收边、远层散开，让卡片从背景上"浮"起来。
  static List<BoxShadow> cardShadow(Brightness brightness) {
    final bool isLight = brightness == Brightness.light;
    return <BoxShadow>[
      BoxShadow(
        color: AppPalette.shadow.withValues(alpha: isLight ? 0.04 : 0.28),
        blurRadius: 2,
        offset: const Offset(0, 1),
      ),
      BoxShadow(
        color: AppPalette.shadow.withValues(alpha: isLight ? 0.06 : 0.36),
        blurRadius: 16,
        offset: const Offset(0, 6),
      ),
    ];
  }

  /// 低饱和语义色，只用于成功/警告/错误反馈，不参与装饰。
  static const Color successColor = AppPalette.success;
  static const Color warningColor = AppPalette.warning;
  static const Color errorColor = AppPalette.error;

  /// 根据页面明暗背景返回可读的 Android 状态栏与导航栏图标颜色。
  static SystemUiOverlayStyle systemOverlayStyle(Brightness brightness) {
    return AppSystemUi.overlayStyle(brightness);
  }

  /// 凹槽填充色（搜索框、徽标等低对比底色），不随强调色变化。
  ///
  /// 安全读取：缺少扩展时按 brightness 回退到中性阶，不触发 assert。
  static Color sunkenOf(BuildContext context) {
    final AppSemanticTokens? tokens = Theme.of(
      context,
    ).extension<AppSemanticTokens>();
    if (tokens != null) {
      return tokens.colors.surfaceSunken;
    }
    return Theme.of(context).brightness == Brightness.light
        ? AppPalette.sunken
        : AppPalette.sunkenDark;
  }

  /// 发丝分隔线颜色，不随强调色变化。
  static Color ruleOf(BuildContext context) {
    final AppSemanticTokens? tokens = Theme.of(
      context,
    ).extension<AppSemanticTokens>();
    if (tokens != null) {
      return tokens.colors.borderSubtle;
    }
    return Theme.of(context).brightness == Brightness.light
        ? AppPalette.rule
        : AppPalette.ruleDark;
  }

  /// 创建跟随品牌粉的浅色 Material 3 主题。
  static ThemeData light({
    Color seedColor = const Color(defaultThemeSeedColorValue),
  }) {
    return _buildTheme(Brightness.light, seedColor);
  }

  /// 创建适合夜间观看的深色 Material 3 主题。
  static ThemeData dark({
    Color seedColor = const Color(defaultThemeSeedColorValue),
  }) {
    return _buildTheme(Brightness.dark, seedColor);
  }

  /// 根据明暗模式生成固定的中性阶、圆角与组件样式。
  static ThemeData _buildTheme(Brightness brightness, Color seedColor) {
    final bool isLight = brightness == Brightness.light;
    final AppAccentColors accent = AppAccentColors.resolve(seedColor);
    final AppSemanticTokens tokens = isLight
        ? AppSemanticTokens.light(accent)
        : AppSemanticTokens.dark(accent);
    final ColorScheme colors = isLight
        ? AppColorSchemes.light(accent)
        : AppColorSchemes.dark(accent);

    return ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      // 华为等部分设备缺少某些字形时标题会整段空白。给全局文字准备一组
      // 回退字体，选中字体缺字时依次落到系统无衬线、思源黑体、Noto 上。
      fontFamilyFallback: AppFonts.fallback,
      // 文字层级：统一字重与字距，让页面不再各自 copyWith 字号。
      // 先建默认主题拿到其 TextTheme（颜色由 ColorScheme 决定），再叠加字重。
      textTheme: AppTypography.apply(
        ThemeData(useMaterial3: true, colorScheme: colors).textTheme,
      ),
      extensions: <ThemeExtension<dynamic>>[
        tokens,
        AppThemeAccent(seedColor: seedColor),
      ],
      scaffoldBackgroundColor: tokens.colors.surfaceCanvas,
      dividerColor: tokens.colors.borderSubtle,
      disabledColor: tokens.colors.textDisabled,
      switchTheme: AppComponentThemes.switchTheme(tokens),
      cardTheme: AppComponentThemes.card(tokens),
      inputDecorationTheme: AppComponentThemes.input(tokens, colors),
      elevatedButtonTheme: AppComponentThemes.elevatedButton(),
      filledButtonTheme: AppComponentThemes.filledButton(),
      outlinedButtonTheme: AppComponentThemes.outlinedButton(tokens),
      textButtonTheme: AppComponentThemes.textButton(),
      chipTheme: AppComponentThemes.chip(tokens),
      dialogTheme: AppComponentThemes.dialog(tokens),
      bottomSheetTheme: AppComponentThemes.bottomSheet(tokens),
      appBarTheme: AppComponentThemes.appBar(tokens),
      navigationBarTheme: AppComponentThemes.navigationBar(tokens),
    );
  }
}

/// 保留未经明暗模式调整的主题色，让背景装饰准确跟随用户选择。
class AppThemeAccent extends ThemeExtension<AppThemeAccent> {
  /// 保存本次主题的原始强调色。
  const AppThemeAccent({required this.seedColor});

  final Color seedColor;

  /// 判断用户是否选中了国庆红，避免深色主题调亮后的颜色影响识别。
  bool get isNationalDay => seedColor == AppTheme.nationalDayRed;

  /// 创建更新强调色的主题扩展副本。
  @override
  AppThemeAccent copyWith({Color? seedColor}) =>
      AppThemeAccent(seedColor: seedColor ?? this.seedColor);

  /// 在主题切换动画中平滑过渡原始强调色。
  @override
  AppThemeAccent lerp(covariant AppThemeAccent? other, double t) {
    if (other == null) {
      return this;
    }
    return AppThemeAccent(
      seedColor: Color.lerp(seedColor, other.seedColor, t)!,
    );
  }
}
