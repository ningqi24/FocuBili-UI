import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:focubili/features/classroom/purchased_courses_page.dart';
import 'package:focubili/features/learning/learning_list_page.dart';
import 'package:focubili/features/onboarding/first_launch_gate.dart';
import 'package:focubili/models/video_preview.dart';
import 'package:focubili/services/bilibili_course_service.dart';
import 'package:focubili/services/learning_list_service.dart';
import 'package:focubili/theme/glass.dart';

import 'subscription_compact_ui_test.dart' show loadBetaReviewFonts;
import 'support/app_test_harness.dart';

const bool _captureEnabled = String.fromEnvironment('BETA3_CAPTURE_DIR') != '';

class _CaptureCourseService implements BilibiliCourseService {
  @override
  Future<List<PurchasedCourse>> purchasedCourses() async => const [
    PurchasedCourse(
      id: 42,
      title: '线性代数与空间想象',
      cover: '',
      description: '从矩阵乘法到特征值，建立几何直觉',
      unavailable: false,
      expired: false,
    ),
    PurchasedCourse(
      id: 43,
      title: '概率论入门',
      cover: '',
      description: '随机变量、期望与条件概率',
      unavailable: false,
      expired: false,
    ),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

VideoPreview _sampleVideo() => const VideoPreview(
  bvid: 'BV1Learning2',
  cid: 2001,
  title: '线性代数入门：矩阵乘法的几何意义',
  ownerName: '数学思维课堂',
  parts: <VideoPart>[
    VideoPart(
      pageNumber: 1,
      cid: 2001,
      title: '矩阵与线性变换',
      duration: Duration(minutes: 8),
    ),
  ],
);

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
  }) => RepaintBoundary(
    key: key,
    child: appTestApp(
      debugShowCheckedModeBanner: false,
      themeMode: mode,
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

  Future<LearningListService> seededLearningService() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final LearningListService service = LearningListService(
      preferencesLoader: () async => prefs,
    );
    await service.addVideo(_sampleVideo());
    await service.createFolder('数学', iconId: 'sigma', colorId: 'blue');
    await service.createFolder('英语', iconId: 'language', colorId: 'teal');
    await service.createFolder('物理', iconId: 'atom', colorId: 'purple');
    return service;
  }

  testWidgets('学习清单与分组徽标明暗截图', (tester) async {
    if (!_captureEnabled) return;
    await loadBetaReviewFonts(tester);
    setViewport(tester);
    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final service = await seededLearningService();
      final key = GlobalKey();
      await tester.pumpWidget(
        host(
          key: key,
          mode: mode,
          home: LearningListPage(learningListService: service),
        ),
      );
      await settleFrames(tester);
      expect(find.text('学习清单'), findsOneWidget);
      expect(find.text('数学'), findsOneWidget);
      expect(find.byType(BackdropFilter), findsNothing);
      expect(tester.takeException(), isNull);
      await capture(
        tester,
        key,
        mode == ThemeMode.light ? 'learning-list-light' : 'learning-list-dark',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('学习清单删除分组玻璃弹窗明暗截图', (tester) async {
    if (!_captureEnabled) return;
    await loadBetaReviewFonts(tester);
    setViewport(tester);
    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final service = await seededLearningService();
      final state = await service.loadState();
      final folderId = state.folders.first.id;
      final key = GlobalKey();
      await tester.pumpWidget(
        host(
          key: key,
          mode: mode,
          home: LearningListPage(learningListService: service),
        ),
      );
      await settleFrames(tester);
      final manageFinder = find.byKey(Key('manage-learning-folder-$folderId'));
      await tester.ensureVisible(manageFinder);
      await tester.pumpAndSettle();
      await tester.tap(manageFinder);
      await settleFrames(tester);
      await tester.tap(find.byKey(const Key('delete-learning-folder')));
      await settleFrames(tester);
      expect(find.byType(AppGlassAlertDialog), findsOneWidget);
      expect(find.text('删除学科分组'), findsOneWidget);
      expect(find.byType(BackdropFilter), findsWidgets);
      expect(tester.takeException(), isNull);
      await capture(
        tester,
        key,
        mode == ThemeMode.light
            ? 'learning-delete-dialog-light'
            : 'learning-delete-dialog-dark',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('首次启动用户协议页明暗截图', (tester) async {
    if (!_captureEnabled) return;
    await loadBetaReviewFonts(tester);
    setViewport(tester);
    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final key = GlobalKey();
      await tester.pumpWidget(
        host(
          key: key,
          mode: mode,
          home: const FirstLaunchGate(child: Scaffold(body: Text('测试主页'))),
        ),
      );
      await tester.pump();
      await settleFrames(tester);
      expect(find.byKey(const Key('user-agreement-page')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await capture(
        tester,
        key,
        mode == ThemeMode.light
            ? 'onboarding-agreement-light'
            : 'onboarding-agreement-dark',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('已购课程页明暗截图', (tester) async {
    if (!_captureEnabled) return;
    await loadBetaReviewFonts(tester);
    setViewport(tester);
    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final key = GlobalKey();
      await tester.pumpWidget(
        host(
          key: key,
          mode: mode,
          home: PurchasedCoursesPage(service: _CaptureCourseService()),
        ),
      );
      await settleFrames(tester);
      expect(find.text('已购课程'), findsOneWidget);
      expect(find.text('线性代数与空间想象'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await capture(
        tester,
        key,
        mode == ThemeMode.light
            ? 'classroom-purchased-courses-light'
            : 'classroom-purchased-courses-dark',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });
}
