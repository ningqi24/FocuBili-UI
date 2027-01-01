import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:focubili/core/ui/ui.dart';
import 'package:focubili/core/widgets/editable_card_board.dart';
import 'package:focubili/core/widgets/home_theme_background.dart';
import 'package:focubili/features/common/video_save_destination_dialog.dart';
import 'package:focubili/models/dashboard_layout.dart'
    show DashboardCardDefinition;
import 'package:focubili/theme/theme.dart' show AppTheme;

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
    Color? seedColor,
  }) => RepaintBoundary(
    key: key,
    child: appTestApp(
      debugShowCheckedModeBanner: false,
      themeMode: mode,
      seedColor: seedColor,
      builder: reviewBuilder(textScale),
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

  void setViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
  }

  List<DashboardCardDefinition> sampleCards() => <DashboardCardDefinition>[
    DashboardCardDefinition(
      id: 'card-a',
      title: '继续观看',
      icon: Icons.play_circle_outline,
      sectionTitle: '首页卡片',
      builder: (BuildContext context) =>
          const Padding(padding: EdgeInsets.all(16), child: Text('继续观看')),
    ),
    DashboardCardDefinition(
      id: 'card-b',
      title: '专注统计',
      icon: Icons.timelapse_rounded,
      sectionTitle: '首页卡片',
      builder: (BuildContext context) =>
          const Padding(padding: EdgeInsets.all(16), child: Text('专注统计')),
    ),
  ];

  testWidgets('公共组件样张明暗截图', (tester) async {
    if (!_captureEnabled) return;
    await loadBetaReviewFonts(tester);
    setViewport(tester);
    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      final key = GlobalKey();
      await tester.pumpWidget(
        host(key: key, mode: mode, home: const _CommonSamplePage()),
      );
      await settleFrames(tester);
      expect(find.text('公共组件样张'), findsOneWidget);
      expect(find.text('暂无收藏'), findsOneWidget);
      expect(find.text('主操作'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await capture(
        tester,
        key,
        mode == ThemeMode.light ? 'common-sample-light' : 'common-sample-dark',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('国庆首页主题背景明暗截图', (tester) async {
    if (!_captureEnabled) return;
    await loadBetaReviewFonts(tester);
    setViewport(tester);
    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      final key = GlobalKey();
      await tester.pumpWidget(
        host(
          key: key,
          mode: mode,
          seedColor: AppTheme.nationalDayRed,
          home: const Scaffold(
            body: HomeThemeBackground(child: Center(child: Text('国庆主题首页'))),
          ),
        ),
      );
      await settleFrames(tester);
      expect(find.text('国庆主题首页'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await capture(
        tester,
        key,
        mode == ThemeMode.light
            ? 'common-home-background-light'
            : 'common-home-background-dark',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('可编辑卡片看板编辑态明暗截图', (tester) async {
    if (!_captureEnabled) return;
    await loadBetaReviewFonts(tester);
    setViewport(tester);
    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      final key = GlobalKey();
      await tester.pumpWidget(
        host(
          key: key,
          mode: mode,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: EditableCardBoard(
                storageId: 'common-capture-home',
                items: sampleCards(),
                initialEditing: true,
              ),
            ),
          ),
        ),
      );
      await settleFrames(tester);
      expect(
        find.byKey(const ValueKey('dashboard-hide-card-a')),
        findsOneWidget,
      );
      expect(find.text('继续观看'), findsWidgets);
      expect(tester.takeException(), isNull);
      await capture(
        tester,
        key,
        mode == ThemeMode.light
            ? 'common-card-board-light'
            : 'common-card-board-dark',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('视频保存目标对话框明暗截图', (tester) async {
    if (!_captureEnabled) return;
    await loadBetaReviewFonts(tester);
    setViewport(tester);
    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      final key = GlobalKey();
      await tester.pumpWidget(
        host(
          key: key,
          mode: mode,
          home: Builder(
            builder: (BuildContext context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  key: const Key('open-save-destination'),
                  onPressed: () =>
                      chooseVideoSaveDestination(context, count: 3),
                  child: const Text('打开'),
                ),
              ),
            ),
          ),
        ),
      );
      await settleFrames(tester);
      await tester.tap(find.byKey(const Key('open-save-destination')));
      await settleFrames(tester);
      expect(find.text('添加到'), findsOneWidget);
      expect(find.text('学习清单'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await capture(
        tester,
        key,
        mode == ThemeMode.light
            ? 'common-save-destination-light'
            : 'common-save-destination-dark',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });
}

/// 覆盖常用公共组件的样张页：按钮四态、卡片三档、骨架屏与空状态。
class _CommonSamplePage extends StatelessWidget {
  const _CommonSamplePage();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('公共组件样张')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Text('按钮', style: theme.textTheme.titleMedium),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              AppButton(label: '主操作', onPressed: () {}),
              AppButton(
                label: '次操作',
                variant: AppButtonVariant.tonal,
                onPressed: () {},
              ),
              AppButton(
                label: '弱操作',
                variant: AppButtonVariant.outlined,
                onPressed: () {},
              ),
              AppButton(
                label: '文字',
                variant: AppButtonVariant.text,
                onPressed: () {},
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('卡片', style: theme.textTheme.titleMedium),
          const AppCard(child: Text('默认卡片')),
          const SizedBox(height: 12),
          const AppCard(variant: AppCardVariant.raised, child: Text('抬升卡片')),
          const SizedBox(height: 12),
          const AppCard(variant: AppCardVariant.glass, child: Text('玻璃卡片')),
          const SizedBox(height: 16),
          Text('骨架屏', style: theme.textTheme.titleMedium),
          const AppSkeleton(width: 220, height: 16),
          const SizedBox(height: 12),
          const AppSkeleton(width: 160, height: 16),
          const SizedBox(height: 16),
          const AppEmptyState(
            icon: Icons.inbox_outlined,
            title: '暂无收藏',
            description: '去搜索页找点喜欢的视频',
            actionLabel: '去搜索',
          ),
        ],
      ),
    );
  }
}
