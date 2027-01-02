import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:focubili/features/search/search_page.dart';
import 'package:focubili/models/video_preview.dart';
import 'package:focubili/services/bilibili_service.dart';

import 'subscription_compact_ui_test.dart' show loadBetaReviewFonts;
import 'support/app_test_harness.dart';

const bool _captureEnabled = String.fromEnvironment('BETA3_CAPTURE_DIR') != '';

class _CaptureSearchService implements BilibiliService {
  _CaptureSearchService({
    this.suggestions = const <String>['星球动画', '星球研究所'],
    this.results = const <VideoSearchResult>[],
  });

  final List<String> suggestions;
  final List<VideoSearchResult> results;

  @override
  Future<VideoSearchPage> searchVideos(
    String keyword, {
    int page = 1,
    VideoSearchFilter filter = const VideoSearchFilter(),
  }) async => VideoSearchPage(results: results, page: page, totalPages: 1);

  @override
  Future<List<String>> suggestKeywords(String input) async => suggestions;

  @override
  Future<VideoPreview> lookupVideo(String input) async =>
      VideoPreview.placeholder();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

VideoSearchResult _sampleResult(String bvid, String title) => VideoSearchResult(
  bvid: bvid,
  title: title,
  ownerName: '数学思维课堂',
  duration: const Duration(minutes: 12, seconds: 34),
  thumbnailUrl: '',
  publishedAt: DateTime(2026, 7, 15),
  playCount: 563000,
  danmakuCount: 1692,
  episodeCountText: '全12集',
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

  testWidgets('搜索框聚焦态明暗截图', (tester) async {
    if (!_captureEnabled) return;
    await loadBetaReviewFonts(tester);
    setViewport(tester);
    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'focubili_search_history': <String>['线性代数', '矩阵乘法'],
      });
      final key = GlobalKey();
      await tester.pumpWidget(
        host(
          key: key,
          mode: mode,
          home: SearchPage(service: _CaptureSearchService()),
        ),
      );
      await settleFrames(tester);
      await tester.tap(find.byKey(const Key('search-input-field')));
      await tester.pump();
      await settleFrames(tester);
      expect(find.byKey(const Key('search-input-field')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await capture(
        tester,
        key,
        mode == ThemeMode.light ? 'search-focus-light' : 'search-focus-dark',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('搜索结果与候选词高亮明暗截图', (tester) async {
    if (!_captureEnabled) return;
    await loadBetaReviewFonts(tester);
    setViewport(tester);
    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'focubili_search_history': <String>['线性代数'],
      });
      final service = _CaptureSearchService(
        suggestions: const <String>['星球动画', '星球研究所'],
        results: <VideoSearchResult>[
          _sampleResult('BV1GJ411x7h7', '矩阵乘法就是线性空间的复合映射'),
          _sampleResult('BV1GJ411x7h8', '线性变换与特征值的几何直觉'),
        ],
      );
      final key = GlobalKey();
      await tester.pumpWidget(
        host(
          key: key,
          mode: mode,
          home: SearchPage(service: service),
        ),
      );
      await settleFrames(tester);
      await tester.enterText(find.byKey(const Key('search-input-field')), '星球');
      await tester.pump(const Duration(milliseconds: 400));
      await settleFrames(tester);
      expect(
        find.byKey(const ValueKey<String>('search-suggestion-0-星球动画')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await capture(
        tester,
        key,
        mode == ThemeMode.light
            ? 'search-highlight-light'
            : 'search-highlight-dark',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('搜索历史与候选词列表明暗截图', (tester) async {
    if (!_captureEnabled) return;
    await loadBetaReviewFonts(tester);
    setViewport(tester);
    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'focubili_search_history': <String>['线性代数', '矩阵乘法', '特征值'],
      });
      final key = GlobalKey();
      await tester.pumpWidget(
        host(
          key: key,
          mode: mode,
          home: SearchPage(service: _CaptureSearchService()),
        ),
      );
      await settleFrames(tester);
      await tester.tap(find.byKey(const Key('search-input-field')));
      await tester.pump();
      await settleFrames(tester);
      expect(find.byKey(const Key('search-history-section')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await capture(
        tester,
        key,
        mode == ThemeMode.light
            ? 'search-history-light'
            : 'search-history-dark',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('搜索空结果空状态明暗截图', (tester) async {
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
          home: SearchPage(service: _CaptureSearchService()),
        ),
      );
      await settleFrames(tester);
      await tester.enterText(
        find.byKey(const Key('search-input-field')),
        '不存在的关键词',
      );
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await settleFrames(tester);
      // 空结果页：加载到第 1 页但没有任何结果时显示“暂无符合筛选条件”空状态。
      expect(find.text('已加载结果中暂无符合筛选条件的视频。'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await capture(
        tester,
        key,
        mode == ThemeMode.light ? 'search-empty-light' : 'search-empty-dark',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });
}
