import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:focubili/features/splash/splash_screen.dart';
import 'package:focubili/theme/theme.dart';

import 'subscription_compact_ui_test.dart' show loadBetaReviewFonts;
import 'support/app_test_harness.dart';

const bool _captureEnabled = String.fromEnvironment('BETA3_CAPTURE_DIR') != '';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Widget Function(BuildContext, Widget?) reviewBuilder(double textScale) {
    return (BuildContext context, Widget? child) {
      final ThemeData theme = Theme.of(context);
      final TextStyle base = (theme.textTheme.bodyMedium ?? const TextStyle())
          .copyWith(
            fontFamily: 'BetaReview',
            fontFamilyFallback: const <String>['BetaReview', 'NotoColorEmoji'],
          );
      return MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: true,
          textScaler: TextScaler.linear(textScale),
        ),
        child: Theme(
          data: theme.copyWith(
            textTheme: theme.textTheme.apply(
              fontFamily: 'BetaReview',
              fontFamilyFallback: const <String>[
                'BetaReview',
                'NotoColorEmoji',
              ],
            ),
            primaryTextTheme: theme.primaryTextTheme.apply(
              fontFamily: 'BetaReview',
              fontFamilyFallback: const <String>[
                'BetaReview',
                'NotoColorEmoji',
              ],
            ),
            textButtonTheme: TextButtonThemeData(
              style: (theme.textButtonTheme.style ?? const ButtonStyle())
                  .copyWith(
                    textStyle: const WidgetStatePropertyAll<TextStyle>(
                      TextStyle(
                        fontFamily: 'BetaReview',
                        fontFamilyFallback: <String>[
                          'BetaReview',
                          'NotoColorEmoji',
                        ],
                      ),
                    ),
                  ),
            ),
            filledButtonTheme: FilledButtonThemeData(
              style: (theme.filledButtonTheme.style ?? const ButtonStyle())
                  .copyWith(
                    textStyle: const WidgetStatePropertyAll<TextStyle>(
                      TextStyle(
                        fontFamily: 'BetaReview',
                        fontFamilyFallback: <String>[
                          'BetaReview',
                          'NotoColorEmoji',
                        ],
                      ),
                    ),
                  ),
            ),
            outlinedButtonTheme: OutlinedButtonThemeData(
              style: (theme.outlinedButtonTheme.style ?? const ButtonStyle())
                  .copyWith(
                    textStyle: const WidgetStatePropertyAll<TextStyle>(
                      TextStyle(
                        fontFamily: 'BetaReview',
                        fontFamilyFallback: <String>[
                          'BetaReview',
                          'NotoColorEmoji',
                        ],
                      ),
                    ),
                  ),
            ),
            chipTheme: theme.chipTheme.copyWith(
              labelStyle: (theme.chipTheme.labelStyle ?? const TextStyle())
                  .copyWith(
                    fontFamily: 'BetaReview',
                    fontFamilyFallback: const <String>[
                      'BetaReview',
                      'NotoColorEmoji',
                    ],
                  ),
            ),
            appBarTheme: theme.appBarTheme.copyWith(
              titleTextStyle: theme.appBarTheme.titleTextStyle?.copyWith(
                fontFamily: 'BetaReview',
                fontFamilyFallback: const <String>[
                  'BetaReview',
                  'NotoColorEmoji',
                ],
              ),
            ),
          ),
          child: DefaultTextStyle(style: base, child: child!),
        ),
      );
    };
  }

  Widget host({
    required GlobalKey key,
    required Widget home,
    required ThemeMode mode,
    AppThemeBootstrap? initialTheme,
  }) => RepaintBoundary(
    key: key,
    child: appTestApp(
      debugShowCheckedModeBanner: false,
      themeMode: mode,
      initialTheme: initialTheme,
      builder: reviewBuilder(1),
      home: home,
    ),
  );

  Future<void> settleFrames(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }
  }

  Future<void> capture(WidgetTester tester, GlobalKey key, String name) async {
    const directory = String.fromEnvironment('BETA3_CAPTURE_DIR');
    if (directory.isEmpty) return;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      await Directory(directory).create(recursive: true);
      await File(
        '$directory/$name.png',
      ).writeAsBytes(png!.buffer.asUint8List());
      image.dispose();
    });
  }

  void setViewport(WidgetTester tester, {Size size = const Size(390, 844)}) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
  }

  /// 让手写动画走完并停留一帧，确保截图里笔画完整。
  Future<void> finishHandwriting(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 1700));
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('启动页明暗截图', (tester) async {
    if (!_captureEnabled) return;
    await loadBetaReviewFonts(tester);
    setViewport(tester);
    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      final key = GlobalKey();
      await tester.pumpWidget(
        host(key: key, mode: mode, home: const SplashScreen()),
      );
      await finishHandwriting(tester);
      expect(find.byKey(const Key('splash-handwriting')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await capture(
        tester,
        key,
        mode == ThemeMode.light ? 'splash-light' : 'splash-dark',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('冷启动首帧主题恢复截图', (tester) async {
    if (!_captureEnabled) return;
    await loadBetaReviewFonts(tester);
    setViewport(tester);
    // 场景 1：系统浅色 + 用户选深色 → 首帧深色主题、恒白底、深色强调笔迹。
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final keyDark = GlobalKey();
    await tester.pumpWidget(
      host(
        key: keyDark,
        mode: ThemeMode.system,
        initialTheme: const AppThemeBootstrap(mode: ThemeMode.dark),
        home: const SplashScreen(),
      ),
    );
    await finishHandwriting(tester);
    final BuildContext darkContext = tester.element(
      find.byKey(const Key('splash-handwriting')),
    );
    expect(Theme.of(darkContext).brightness, Brightness.dark);
    expect(darkContext.tokens.colors.splashBackground, AppPalette.white);
    expect(tester.takeException(), isNull);
    await capture(tester, keyDark, 'splash-cold-systemlight-userdark');

    // 场景 2：系统深色 + 用户选浅色 → 首帧浅色主题、恒白底、浅色强调笔迹。
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    final keyLight = GlobalKey();
    await tester.pumpWidget(
      host(
        key: keyLight,
        mode: ThemeMode.system,
        initialTheme: const AppThemeBootstrap(mode: ThemeMode.light),
        home: const SplashScreen(),
      ),
    );
    await finishHandwriting(tester);
    final BuildContext lightContext = tester.element(
      find.byKey(const Key('splash-handwriting')),
    );
    expect(Theme.of(lightContext).brightness, Brightness.light);
    expect(lightContext.tokens.colors.splashBackground, AppPalette.white);
    expect(tester.takeException(), isNull);
    await capture(tester, keyLight, 'splash-cold-systemdark-userlight');
  });
}
