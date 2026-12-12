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
    final ColorScheme colors = theme.colorScheme;

    test('${brightness.name}: 文字颜色来自 ColorScheme 而不是 Typography', () {
      // ThemeData 会把 textTheme 的颜色补成 onSurface；关键是它等于
      // 本主题的 onSurface，而不是 Typography 里写死的那种纯黑/纯白。
      expect(theme.textTheme.bodyMedium?.color, colors.onSurface);
      expect(theme.textTheme.titleMedium?.color, colors.onSurface);
      expect(theme.textTheme.labelLarge?.color, colors.onSurface);
    });

    test('${brightness.name}: 文字与背景有足够对比', () {
      final double textL = colors.onSurface.computeLuminance();
      final double surfaceL = colors.surface.computeLuminance();
      // 亮度差至少 0.5，确保不是白底白字。
      expect((textL - surfaceL).abs(), greaterThan(0.5));
    });

    test('${brightness.name}: 字重与行高按设计令牌生效', () {
      expect(theme.textTheme.titleMedium?.fontWeight, FontWeight.w600);
      expect(theme.textTheme.bodyMedium?.height, 1.45);
    });
  }
}
