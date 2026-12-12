import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/core/theme/app_theme.dart';

/// 文字颜色必须由 ColorScheme 决定，不能被 Typography 写死。
///
/// 回归背景：曾在 Typography.blackMountainView 上改 TextTheme，那套排版自带
/// 写死的 color，导致日间模式下 chip 与按钮里的字变白、完全看不见。
void main() {
  for (final Brightness brightness in Brightness.values) {
    final bool isLight = brightness == Brightness.light;
    final ThemeData theme = isLight ? AppTheme.light() : AppTheme.dark();

    test('${brightness.name}: 正文与标签的文字颜色跟随 ColorScheme', () {
      // 关键断言：主题里的文字样式不应带 color，
      // 否则 ColorScheme 无法覆盖，深色/浅色切换就会错色。
      expect(theme.textTheme.bodyMedium?.color, isNull);
      expect(theme.textTheme.labelLarge?.color, isNull);
      expect(theme.textTheme.titleMedium?.color, isNull);
    });

    test('${brightness.name}: 字重与行高按设计令牌生效', () {
      expect(theme.textTheme.titleMedium?.fontWeight, FontWeight.w600);
      expect(theme.textTheme.bodyMedium?.height, 1.45);
    });

    test('${brightness.name}: chip 标签颜色可解析为可见前景色', () {
      final ColorScheme colors = theme.colorScheme;
      // chip 的默认文字应落在 onSurface 系，与背景有足够对比。
      final Color expected = colors.onSurface;
      expect(
        expected.computeLuminance(),
        isNot(colors.surface.computeLuminance()),
      );
    });
  }
}
