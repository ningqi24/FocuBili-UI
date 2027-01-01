import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/theme/theme.dart';
import 'support/app_test_harness.dart';

/// 计算两个颜色的 WCAG 对比度，用于验证正文可读性。
double contrastRatio(Color a, Color b) {
  final double la = a.computeLuminance();
  final double lb = b.computeLuminance();
  final double lighter = la > lb ? la : lb;
  final double darker = la > lb ? lb : la;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('语义 Token 注入', () {
    for (final Brightness brightness in Brightness.values) {
      final ThemeData theme = brightness == Brightness.light
          ? AppTheme.light()
          : AppTheme.dark();

      test('${brightness.name}: AppSemanticTokens 与 AppThemeAccent 均已注入', () {
        final AppSemanticTokens? tokens = theme.extension<AppSemanticTokens>();
        expect(tokens, isNotNull);
        expect(tokens!.brightness, brightness);
        expect(theme.extension<AppThemeAccent>(), isNotNull);
        expect(tokens.colors.accent, theme.colorScheme.primary);
      });

      test('${brightness.name}: 正文与背景对比度达标', () {
        final AppSemanticTokens tokens = theme.extension<AppSemanticTokens>()!;
        final Color canvas = tokens.colors.surfaceCanvas;
        expect(
          contrastRatio(tokens.colors.textPrimary, canvas),
          greaterThan(4.5),
        );
        expect(
          contrastRatio(tokens.colors.textSecondary, canvas),
          greaterThan(4.5),
        );
      });
    }
  });

  group('AppSemanticTokens.lerp', () {
    test('明暗之间逐字段平滑插值', () {
      final AppSemanticTokens light = AppTheme.light()
          .extension<AppSemanticTokens>()!;
      final AppSemanticTokens dark = AppTheme.dark()
          .extension<AppSemanticTokens>()!;

      expect(
        light.lerp(dark, 0).colors.surfaceCanvas,
        light.colors.surfaceCanvas,
      );
      expect(
        light.lerp(dark, 1).colors.surfaceCanvas,
        dark.colors.surfaceCanvas,
      );
      final AppSemanticTokens mid = light.lerp(dark, 0.5);
      expect(
        mid.colors.surfaceCanvas,
        Color.lerp(light.colors.surfaceCanvas, dark.colors.surfaceCanvas, 0.5),
      );
      expect(mid.glass.barBlur, light.glass.barBlur);
      expect(mid.shadows.card.length, light.shadows.card.length);
      expect(light.lerp(dark, 0.25).brightness, Brightness.light);
      expect(mid.brightness, Brightness.dark);
      expect(light.lerp(dark, 0.75).brightness, Brightness.dark);
      expect(light.lerp(null, 0.5), same(light));
    });
  });

  group('context.tokens', () {
    testWidgets('缺少扩展时触发断言', (WidgetTester tester) async {
      await tester.pumpWidget(
        appTestApp(
          theme: ThemeData(),
          home: Builder(
            builder: (BuildContext context) {
              context.tokens;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(tester.takeException(), isA<AssertionError>());
    });

    testWidgets('使用 AppTheme 时可读取对应语义 Token', (WidgetTester tester) async {
      late AppSemanticTokens read;
      await tester.pumpWidget(
        appTestApp(
          themeMode: ThemeMode.dark,
          home: Builder(
            builder: (BuildContext context) {
              read = context.tokens;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(read.brightness, Brightness.dark);
    });
  });

  group('AppSemanticSizes', () {
    test('弹窗可滚动正文最大高度比例统一为 0.6', () {
      expect(AppSizeRaw.dialogScrollMaxHeightFactor, 0.6);
      expect(const AppSemanticSizes().dialogScrollMaxHeightFactor, 0.6);
    });
  });

  group('手写 ColorScheme', () {
    test('品牌粉明暗主色来自手写令牌', () {
      expect(AppTheme.light().colorScheme.primary, AppPalette.brand);
      expect(AppTheme.dark().colorScheme.primary, AppPalette.brandDark);
      expect(AppTheme.light().colorScheme.onSurface, AppPalette.ink);
      expect(AppTheme.dark().colorScheme.onSurface, AppPalette.inkDark);
    });
  });

  group('AppFonts.preload', () {
    test('字体资源缺失时静默完成', () async {
      await expectLater(AppFonts.preload(), completes);
    });
  });
}
