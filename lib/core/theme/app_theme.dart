import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tokens.dart';

/// 集中保存应用主题，避免每个页面重复定义颜色和控件样式。
///
/// 视觉遵循“Quiet Focus 静谧专注”设计规范：中性阶固定，默认强调色为 B站粉，
/// 只有用户主动选择时才允许切换为其它低饱和强调色。
abstract final class AppTheme {
  static const Color _brandColor = Color(0xFFFB7299);

  /// 国庆红的持久化色值，与设置页色块使用同一个常量。
  static const int nationalDayRedValue = 0xFFCE2D35;

  /// 国庆红的原始主题色，同时用于识别首页的节日装饰。
  static const Color nationalDayRed = Color(nationalDayRedValue);

  /// 中性阶令牌：纸面背景、卡片表面、下沉填充与发丝分隔线。
  static const Color _paperLight = Color(0xFFFAFAF8);
  static const Color _surfaceLight = Color(0xFFFFFFFF);
  static const Color _sunkenLight = Color(0xFFF1F0EC);
  static const Color _ruleLight = Color(0xFFE4E3DE);
  static const Color _mutedLight = Color(0xFF6E6E78);
  static const Color _inkLight = Color(0xFF1A1A20);
  static const Color _backgroundDark = Color(0xFF121216);
  static const Color _surfaceDark = Color(0xFF1C1C22);
  static const Color _sunkenDark = Color(0xFF232329);
  static const Color _ruleDark = Color(0xFF2E2E36);
  static const Color _mutedDark = Color(0xFF9B9BA5);
  static const Color _inkDark = Color(0xFFEDEDF2);

  /// 圆角令牌：单一数据源在 [AppRadius]，这里只是保留旧名以免调用点改动。
  static const double radiusCard = AppRadius.card;
  static const double radiusPanel = AppRadius.panel;
  static const double radiusControl = AppRadius.md;

  /// 卡片柔和双层投影：近层收边、远层散开，让卡片从背景上"浮"起来。
  ///
  /// 单层阴影在小圆角上容易显脏，双层叠加后边缘更自然；elevation 保持 0，
  /// 层次全部由这里的模糊半径控制。
  static List<BoxShadow> cardShadow(Brightness brightness) {
    final bool isLight = brightness == Brightness.light;
    return <BoxShadow>[
      BoxShadow(
        color: const Color(0xFF1A1A20).withValues(alpha: isLight ? 0.04 : 0.28),
        blurRadius: 2,
        offset: const Offset(0, 1),
      ),
      BoxShadow(
        color: const Color(0xFF1A1A20).withValues(alpha: isLight ? 0.06 : 0.36),
        blurRadius: 16,
        offset: const Offset(0, 6),
      ),
    ];
  }

  /// 低饱和语义色，只用于成功/警告/错误反馈，不参与装饰。
  static const Color successColor = Color(0xFF4F7A5F);
  static const Color warningColor = Color(0xFF8A6A33);
  static const Color errorColor = Color(0xFFA8443C);

  /// 根据页面明暗背景返回可读的 Android 状态栏与导航栏图标颜色。
  static SystemUiOverlayStyle systemOverlayStyle(Brightness brightness) {
    final bool isLight = brightness == Brightness.light;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isLight ? Brightness.dark : Brightness.light,
      statusBarBrightness: isLight ? Brightness.light : Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: isLight
          ? Brightness.dark
          : Brightness.light,
    );
  }

  /// 凹槽填充色（搜索框、徽标等低对比底色），不随强调色变化。
  static Color sunkenOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.light
      ? _sunkenLight
      : _sunkenDark;

  /// 发丝分隔线颜色，不随强调色变化。
  static Color ruleOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.light ? _ruleLight : _ruleDark;

  /// 在全站默认文字层级上调整字重与行高。
  ///
  /// 关键：不能在 Typography.blackMountainView 上改。那套排版自带写死的
  /// 黑/白 color，ColorScheme 就再也管不到文字颜色 —— 表现为日间模式下
  /// chip、按钮里的字变成白色，看不见。
  /// 因此这里只 copyWith 字重与行高，color 保持为空，让上层按 ColorScheme 解析。
  static TextTheme _buildTextTheme(TextTheme base) {
    return base.copyWith(
      // 大标题：页面主标题，字重降低一档让界面更轻盈。
      headlineSmall: base.headlineSmall?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
      ),
      // 区块标题。
      titleLarge: base.titleLarge?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
      ),
      titleMedium: base.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      titleSmall: base.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      // 正文：行高放宽到 1.45，中文长时间阅读更舒适。
      bodyLarge: base.bodyLarge?.copyWith(height: 1.45),
      bodyMedium: base.bodyMedium?.copyWith(height: 1.45),
      bodySmall: base.bodySmall?.copyWith(height: 1.4),
      // 标签与按钮。
      labelLarge: base.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
    );
  }

  /// 创建跟随静谧蓝的浅色 Material 3 主题。
  static ThemeData light({Color seedColor = _brandColor}) {
    return _buildTheme(Brightness.light, seedColor);
  }

  /// 创建适合夜间观看的深色 Material 3 主题。
  static ThemeData dark({Color seedColor = _brandColor}) {
    return _buildTheme(Brightness.dark, seedColor);
  }

  /// Preserves a chosen accent's chroma while meeting text contrast on its surface.
  static Color _accessibleAccent(
    Color seed,
    Color surface,
    Brightness brightness,
  ) {
    final target = brightness == Brightness.dark ? Colors.white : Colors.black;
    final background = surface.computeLuminance();
    for (var step = 0; step <= 20; step++) {
      final candidate = Color.lerp(seed, target, step / 20)!;
      final luminance = candidate.computeLuminance();
      final contrast = luminance > background
          ? (luminance + 0.05) / (background + 0.05)
          : (background + 0.05) / (luminance + 0.05);
      if (contrast >= 4.5) return candidate;
    }
    return target;
  }

  /// 根据明暗模式生成固定的中性阶、圆角与组件样式。
  static ThemeData _buildTheme(Brightness brightness, Color seedColor) {
    final bool isLight = brightness == Brightness.light;
    final Color paper = isLight ? _paperLight : _backgroundDark;
    final Color surface = isLight ? _surfaceLight : _surfaceDark;
    final Color sunken = isLight ? _sunkenLight : _sunkenDark;
    final Color rule = isLight ? _ruleLight : _ruleDark;
    final Color muted = isLight ? _mutedLight : _mutedDark;
    final Color ink = isLight ? _inkLight : _inkDark;

    ColorScheme colors =
        ColorScheme.fromSeed(
          seedColor: seedColor,
          brightness: brightness,
          dynamicSchemeVariant: seedColor == _brandColor
              ? DynamicSchemeVariant.tonalSpot
              : DynamicSchemeVariant.fidelity,
        ).copyWith(
          // 中性阶不随强调色变化，保证界面色调统一简约。
          surface: surface,
          onSurface: ink,
          onSurfaceVariant: muted,
          outlineVariant: rule,
          error: isLight ? errorColor : const Color(0xFFC9736B),
          onError: isLight ? Colors.white : const Color(0xFF2A1210),
        );
    if (seedColor == _brandColor) {
      // B站粉的精确令牌：主色与容器色直接取自设计规范。
      colors = colors.copyWith(
        primary: isLight ? _brandColor : const Color(0xFFFFB3C8),
        onPrimary: isLight ? Colors.white : const Color(0xFF3A0A1A),
        primaryContainer: isLight
            ? const Color(0xFFFDE3EB)
            : const Color(0xFF5E2237),
        onPrimaryContainer: isLight
            ? const Color(0xFF6A1B33)
            : const Color(0xFFFFD9E4),
      );
    } else {
      final accent = _accessibleAccent(seedColor, colors.surface, brightness);
      colors = colors.copyWith(
        primary: accent,
        onPrimary: accent.computeLuminance() > 0.179
            ? Colors.black
            : Colors.white,
      );
    }
    return ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      // 华为等部分设备缺少某些字形时标题会整段空白。给全局文字准备一组
      // 回退字体，选中字体缺字时依次落到系统无衬线、思源黑体、Noto 上。
      fontFamilyFallback: const <String>[
        'HarmonyOS Sans SC',
        'Source Han Sans SC',
        'Noto Sans CJK SC',
        'Noto Sans SC',
        'Droid Sans Fallback',
        'sans-serif',
      ],
      // 文字层级：统一字重与字距，让页面不再各自 copyWith 字号。
      // 具体数值仍在 Material 默认尺度上，只调整可读性相关的部分。
      // 先建默认主题拿到其 TextTheme（颜色由 ColorScheme 决定），再叠加字重。
      textTheme: _buildTextTheme(
        ThemeData(useMaterial3: true, colorScheme: colors).textTheme,
      ),
      extensions: <ThemeExtension<dynamic>>[
        AppThemeAccent(seedColor: seedColor),
      ],
      scaffoldBackgroundColor: paper,
      dividerColor: rule,
      disabledColor: muted.withValues(alpha: 0.5),
      switchTheme: SwitchThemeData(
        // 开关滑块独立配色，任意强调色下都使用柔白圆圈而非黑色前景。
        thumbColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.disabled)) {
            return colors.onSurface.withValues(alpha: 0.38);
          }
          return states.contains(WidgetState.selected)
              ? const Color(0xFFFFF8F2)
              : colors.onSurfaceVariant;
        }),
      ),
      cardTheme: CardThemeData(
        // 用柔和投影代替 1px 描边：描边让卡片和背景贴在同一层，投影才有厚度。
        // elevation 必须大于 0，Material 才会真正绘制 shadowColor。
        elevation: 3,
        color: surface,
        shadowColor: const Color(0xFF1A1A20).withValues(alpha: 0.16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: sunken,
        hintStyle: TextStyle(color: muted, fontSize: 14),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: BorderSide(color: colors.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: BorderSide(color: colors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: BorderSide(color: colors.error, width: 2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(0, 44),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusControl),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 44),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusControl),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          side: BorderSide(color: rule),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusControl),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusControl),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        elevation: 0,
        pressElevation: 0,
        backgroundColor: sunken,
        selectedColor: colors.primaryContainer,
        side: BorderSide(color: rule),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        // 必须显式给颜色：ChipThemeData.labelStyle 会整体替换默认标签样式，
        // 留空时不同 Flutter 版本兜底不同，曾导致日间模式白字看不见。
        labelStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: colors.onSurface,
        ),
        // 选中态用容器前景色，与 primaryContainer 配对。
        secondaryLabelStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: colors.onPrimaryContainer,
        ),
        // 勾选图标同样跟随前景色。
        checkmarkColor: colors.onPrimaryContainer,
      ),
      dialogTheme: DialogThemeData(
        elevation: 0,
        backgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusPanel),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        elevation: 0,
        backgroundColor: surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      appBarTheme: AppBarTheme(
        systemOverlayStyle: systemOverlayStyle(brightness),
        // 透明顶栏 + 页面自身的高斯模糊：下方极光透上来，
        // 不再出现「顶栏一条纯色、下面一片雾气」的硬分界。
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          color: ink,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        backgroundColor: surface,
        indicatorColor: colors.primaryContainer,
        elevation: 0,
        // 药丸形选中指示器。
        indicatorShape: const StadiumBorder(),
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData>((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: colors.onPrimaryContainer);
          }
          return IconThemeData(color: colors.onSurfaceVariant);
        }),
      ),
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
