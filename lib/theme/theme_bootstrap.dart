import 'package:flutter/material.dart';

import '../services/app_theme_mode_service.dart';

/// 启动前预读到的首帧主题：外观模式与主题强调色。
///
/// [AppThemeBootstrap.load] 在 runApp 前读取本机保存的偏好，让首帧直接以
/// 正确的明暗与强调色绘制，避免启动页笔迹与主题在第一个异步回包时闪变。
@immutable
class AppThemeBootstrap {
  const AppThemeBootstrap({
    this.mode = ThemeMode.system,
    this.seedColor = const Color(defaultThemeSeedColorValue),
  });

  /// 已保存的外观模式；没有记录、读取失败或超时时为跟随系统。
  final ThemeMode mode;

  /// 已保存的主题强调色；没有记录、读取失败或超时时为品牌粉。
  final Color seedColor;

  /// 启动预读的默认总超时上限。
  static const Duration defaultTimeout = Duration(milliseconds: 400);

  /// 把外观模式与平台亮度解析为实际生效的明暗模式。
  static Brightness brightnessOf(
    ThemeMode mode,
    Brightness platformBrightness,
  ) {
    return switch (mode) {
      ThemeMode.light => Brightness.light,
      ThemeMode.dark => Brightness.dark,
      ThemeMode.system => platformBrightness,
    };
  }

  /// 使用当前实例的模式解析实际明暗模式。
  Brightness resolveBrightness(Brightness platformBrightness) =>
      brightnessOf(mode, platformBrightness);

  /// 读取已保存的外观模式与强调色，超时或异常时回退到安全默认值。
  ///
  /// [AppThemeModeService] 没有实例状态（只有一个 final 的偏好加载器），
  /// 两次读取可以并发执行，并用同一个 400ms 总超时兜底，绝不阻塞启动。
  static Future<AppThemeBootstrap> load({
    AppThemeModeService? service,
    Duration timeout = defaultTimeout,
  }) async {
    final AppThemeModeService themeService =
        service ?? const AppThemeModeService();
    try {
      final List<Object> values = await Future.wait<Object>(<Future<Object>>[
        themeService.load(),
        themeService.loadColor(),
      ]).timeout(timeout);
      return AppThemeBootstrap(
        mode: values[0] as ThemeMode,
        seedColor: values[1] as Color,
      );
    } on Object {
      return const AppThemeBootstrap();
    }
  }
}
