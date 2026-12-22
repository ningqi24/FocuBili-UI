import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 字体资源声明与运行时预加载。
///
/// Phase 1 只落声明与预加载逻辑；字体文件与 pubspec 的 `fonts:` 段在资源就位后
/// 单独提交。资源缺失时 [preload] 静默跳过，不阻断启动也不影响测试。
abstract final class AppFonts {
  /// 应用主字体族名，需与 pubspec 中的 family 名称一致。
  static const String family = 'AppSans';

  /// 随包分发的字体文件路径（资源就位前加载会被静默跳过）。
  static const List<String> assets = <String>[
    'assets/fonts/AppSans-Regular.ttf',
    'assets/fonts/AppSans-Medium.ttf',
    'assets/fonts/AppSans-SemiBold.ttf',
  ];

  /// 系统回退链：华为等设备缺少部分字形时，选中字体缺字会依次落到这些字体。
  static const List<String> fallback = <String>[
    'HarmonyOS Sans SC',
    'Source Han Sans SC',
    'Noto Sans CJK SC',
    'Noto Sans SC',
    'Droid Sans Fallback',
    'sans-serif',
  ];

  /// 启动时字体预读的最长等待；超时静默跳过，不阻塞首帧。
  static const Duration preloadTimeout = Duration(milliseconds: 600);

  /// 预加载随包字体；资源不存在或加载失败时静默返回。
  static Future<void> preload() async {
    // 没有任何字体资源时不调用 FontLoader.load()，避免空加载的未定义行为。
    if (assets.isEmpty) {
      return;
    }
    try {
      final FontLoader loader = FontLoader(family);
      for (final String asset in assets) {
        loader.addFont(rootBundle.load(asset));
      }
      await loader.load();
    } catch (_) {
      // 字体资源尚未随包分发时保持系统默认字体，不阻断启动。
      return;
    }
  }
}

/// 排版层级：统一字重与行高，颜色保持为空由 ColorScheme 解析。
///
/// 关键：不能在 Typography.blackMountainView 上改。那套排版自带写死的
/// 黑/白 color，ColorScheme 就再也管不到文字颜色——表现为日间模式下
/// chip、按钮里的字变成白色，看不见。
abstract final class AppTypography {
  /// 按钮文字样式：所有按钮主题共用，保持 14px / w600 / 字距 0.2。
  static const TextStyle button = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.2,
  );

  /// 在 Material 默认文字层级上叠加字体族、字重与行高。
  static TextTheme apply(TextTheme base) {
    final TextTheme styled = base.apply(
      fontFamily: AppFonts.family,
      fontFamilyFallback: AppFonts.fallback,
    );
    return styled.copyWith(
      // 大标题：页面主标题，字重降低一档让界面更轻盈。
      headlineSmall: styled.headlineSmall?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
      ),
      // 区块标题。
      titleLarge: styled.titleLarge?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
      ),
      titleMedium: styled.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      titleSmall: styled.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      // 正文：行高放宽到 1.45，中文长时间阅读更舒适。
      bodyLarge: styled.bodyLarge?.copyWith(height: 1.45),
      bodyMedium: styled.bodyMedium?.copyWith(height: 1.45),
      bodySmall: styled.bodySmall?.copyWith(height: 1.4),
      // 标签与按钮。
      labelLarge: styled.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
    );
  }
}
