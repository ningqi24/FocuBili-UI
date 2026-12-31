import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:focubili/core/ui/ui.dart';
import 'package:focubili/features/focus/focus_completion_dialog.dart';
import 'package:focubili/features/focus/focus_dashboard.dart';
import 'package:focubili/features/focus/focus_share_preview.dart';
import 'package:focubili/features/focus/focus_statistics_page.dart';
import 'package:focubili/features/focus/focus_timer_controller.dart';
import 'package:focubili/features/focus/player_focus_sheet.dart';
import 'package:focubili/models/focus_session.dart';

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
    double textScale = 1,
  }) => RepaintBoundary(
    key: key,
    child: appTestApp(
      debugShowCheckedModeBanner: false,
      themeMode: mode,
      builder: reviewBuilder(textScale),
      home: home,
    ),
  );

  Future<void> settleFrames(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }
  }

  /// 在真实异步区推进带本地图标（Image.asset）的共享海报，让图片解码完成后才截图。
  Future<void> pumpWithImages(WidgetTester tester, Widget host) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(host);
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        await Future<void>.delayed(const Duration(milliseconds: 40));
      }
      await tester.pump(const Duration(milliseconds: 100));
    });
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

  Future<FocusTimerController> makeController({
    bool withHistory = false,
  }) async {
    final FocusTimerController controller = FocusTimerController(
      tickInterval: const Duration(days: 1),
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    if (withHistory) {
      await controller.startFocus(
        goal: '学习 Flutter',
        duration: const Duration(minutes: 25),
      );
      await controller.endFocusEarly();
      await controller.startFocus(
        goal: '阅读项目文档',
        duration: const Duration(minutes: 45),
      );
      await controller.endFocusEarly();
    }
    return controller;
  }

  FocusSession shareSession() => FocusSession(
    id: 'share-1',
    goal: '看完集合课程',
    plannedDuration: const Duration(minutes: 25),
    startedAt: DateTime(2026, 7, 19, 8),
    accumulatedFocusDuration: const Duration(minutes: 25),
    status: FocusSessionStatus.completed,
    finishedAt: DateTime(2026, 7, 19, 8, 25),
    sourceVideoTitle: '集合的三种常见运算',
  );

  testWidgets('专注首页仪表盘明暗截图', (tester) async {
    if (!_captureEnabled) return;
    await loadBetaReviewFonts(tester);
    setViewport(tester);
    final controller = await makeController(withHistory: true);
    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      final key = GlobalKey();
      await tester.pumpWidget(
        host(
          key: key,
          mode: mode,
          home: Scaffold(
            body: FocusDashboard(
              controller: controller,
              onOpenVideo: () {},
              onOpenStatistics: () {},
            ),
          ),
        ),
      );
      await settleFrames(tester);
      expect(find.byKey(const Key('focus-goal-field')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await capture(
        tester,
        key,
        mode == ThemeMode.light
            ? 'focus-dashboard-light'
            : 'focus-dashboard-dark',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('专注统计看板明暗截图', (tester) async {
    if (!_captureEnabled) return;
    await loadBetaReviewFonts(tester);
    setViewport(tester);
    final controller = await makeController(withHistory: true);
    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      final key = GlobalKey();
      await tester.pumpWidget(
        host(
          key: key,
          mode: mode,
          home: FocusStatisticsPage(controller: controller),
        ),
      );
      await settleFrames(tester);
      expect(find.text('专注数据'), findsOneWidget);
      expect(find.byKey(const Key('focus-trend-line-chart')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await capture(
        tester,
        key,
        mode == ThemeMode.light
            ? 'focus-statistics-light'
            : 'focus-statistics-dark',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('专注清空历史确认弹窗走玻璃明暗截图', (tester) async {
    if (!_captureEnabled) return;
    await loadBetaReviewFonts(tester);
    setViewport(tester);
    final controller = await makeController(withHistory: true);
    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      final key = GlobalKey();
      await tester.pumpWidget(
        host(
          key: key,
          mode: mode,
          home: FocusStatisticsPage(controller: controller),
        ),
      );
      await settleFrames(tester);
      await tester.tap(find.byKey(const Key('clear-focus-history')));
      await settleFrames(tester);
      expect(find.text('清空全部专注历史？'), findsOneWidget);
      expect(find.byType(AppGlassAlertDialog), findsOneWidget);
      expect(find.byType(BackdropFilter), findsWidgets);
      expect(tester.takeException(), isNull);
      await capture(
        tester,
        key,
        mode == ThemeMode.light
            ? 'focus-clear-dialog-light'
            : 'focus-clear-dialog-dark',
      );
      await tester.tap(find.widgetWithText(TextButton, '取消'));
      await settleFrames(tester);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('专注完成庆祝弹窗明暗截图', (tester) async {
    if (!_captureEnabled) return;
    await loadBetaReviewFonts(tester);
    setViewport(tester);
    final FocusSession session =
        FocusSession.start(
          id: 'completed-1',
          goal: '看完课程',
          plannedDuration: const Duration(minutes: 25),
          now: DateTime(2026, 7, 18, 9),
        ).finishAt(
          DateTime(2026, 7, 18, 9, 25),
          finalStatus: FocusSessionStatus.completed,
        );
    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      final key = GlobalKey();
      await tester.pumpWidget(
        host(
          key: key,
          mode: mode,
          home: Builder(
            builder: (BuildContext context) => Scaffold(
              body: FilledButton(
                onPressed: () => showFocusCompletionDialog(context, session),
                child: const Text('打开'),
              ),
            ),
          ),
        ),
      );
      await settleFrames(tester);
      await tester.tap(find.text('打开'));
      await settleFrames(tester);
      expect(find.text('专注已结束，做得好！'), findsOneWidget);
      expect(
        find.byKey(const Key('focus-completion-confetti')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await capture(
        tester,
        key,
        mode == ThemeMode.light
            ? 'focus-completion-dialog-light'
            : 'focus-completion-dialog-dark',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('专注分享海报明暗截图', (tester) async {
    if (!_captureEnabled) return;
    await loadBetaReviewFonts(tester);
    setViewport(tester);
    final session = shareSession();
    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      final key = GlobalKey();
      await pumpWithImages(
        tester,
        host(
          key: key,
          mode: mode,
          home: Scaffold(
            body: Center(
              child: FocusSessionShareCard(
                session: session,
                todayFocusedDuration: const Duration(minutes: 40),
                cumulativeFocusedDuration: const Duration(hours: 3),
              ),
            ),
          ),
        ),
      );
      expect(find.text('FocuBili-UI'), findsOneWidget);
      expect(find.text('看完集合课程'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await capture(
        tester,
        key,
        mode == ThemeMode.light ? 'focus-poster-light' : 'focus-poster-dark',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('播放器专注面板明暗截图', (tester) async {
    if (!_captureEnabled) return;
    await loadBetaReviewFonts(tester);
    setViewport(tester);
    final controller = await makeController();
    await controller.startFocus(
      goal: '看完第二P',
      duration: const Duration(minutes: 12),
    );
    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      final key = GlobalKey();
      await tester.pumpWidget(
        host(
          key: key,
          mode: mode,
          home: Scaffold(
            body: PlayerFocusSheet(
              controller: controller,
              defaultGoal: '看完第二P',
              partRemainingDuration: const Duration(minutes: 12),
              bvid: 'BV1TEST',
              videoTitle: 'Flutter 入门',
              partCid: 456,
              partPageNumber: 2,
              partTitle: '状态管理',
            ),
          ),
        ),
      );
      await settleFrames(tester);
      expect(find.byKey(const Key('player-focus-active')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await capture(
        tester,
        key,
        mode == ThemeMode.light
            ? 'focus-player-sheet-light'
            : 'focus-player-sheet-dark',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });
}
