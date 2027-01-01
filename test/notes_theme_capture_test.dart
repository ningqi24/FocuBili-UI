import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:focubili/features/notes/video_note_detail_page.dart';
import 'package:focubili/features/notes/video_note_share_preview.dart';
import 'package:focubili/features/notes/video_notes_page.dart';
import 'package:focubili/models/video_note.dart';
import 'package:focubili/services/video_note_service.dart';
import 'package:focubili/theme/glass.dart';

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

  Future<void> pumpWithImages(WidgetTester tester, Widget host) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(host);
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        await Future<void>.delayed(const Duration(milliseconds: 30));
      }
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

  Future<VideoNoteService> noteServiceWith(VideoNote note) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final service = VideoNoteService(preferencesLoader: () async => prefs);
    await service.saveNote(note);
    return service;
  }

  VideoNote sampleNote({String? framePath}) {
    final time = DateTime(2026, 7, 15, 19, 1);
    return VideoNote(
      id: 'capture-note-1',
      bvid: 'BV1GJ411x7h7',
      videoTitle: '线性代数入门：矩阵乘法的几何意义',
      ownerName: '数学思维课堂',
      partCid: 100,
      partPageNumber: 1,
      partTitle: '矩阵与线性变换',
      title: '矩阵乘法就是线性空间的复合映射',
      body:
          '把线性变换看成对坐标网格的拉伸与旋转：先应用 B 再应用 A，合起来就是矩阵乘积 AB。\n\n重点：乘法顺序不可交换，AB 与 BA 描述的是不同先后顺序的几何变换。',
      createdAt: time,
      updatedAt: time,
      position: const Duration(minutes: 12, seconds: 34),
      framePath: framePath,
    );
  }

  testWidgets('笔记列表卡片明暗截图', (tester) async {
    if (!_captureEnabled) return;
    await loadBetaReviewFonts(tester);
    setViewport(tester);
    final note = sampleNote();
    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      final service = await noteServiceWith(note);
      final key = GlobalKey();
      await tester.pumpWidget(
        host(
          key: key,
          mode: mode,
          home: VideoNotesPage(noteService: service),
        ),
      );
      await settleFrames(tester);
      expect(find.text('时间点笔记'), findsOneWidget);
      expect(find.text(note.title), findsOneWidget);
      expect(find.byType(BackdropFilter), findsNothing);
      expect(tester.takeException(), isNull);
      await capture(
        tester,
        key,
        mode == ThemeMode.light ? 'notes-list-light' : 'notes-list-dark',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('笔记删除确认玻璃弹窗明暗截图', (tester) async {
    if (!_captureEnabled) return;
    await loadBetaReviewFonts(tester);
    setViewport(tester);
    final note = sampleNote();
    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      final service = await noteServiceWith(note);
      final key = GlobalKey();
      await tester.pumpWidget(
        host(
          key: key,
          mode: mode,
          home: VideoNotesPage(noteService: service),
        ),
      );
      await settleFrames(tester);
      await tester.tap(
        find.byKey(const ValueKey('managed-video-note-menu-capture-note-1')),
      );
      await settleFrames(tester);
      await tester.tap(find.text('删除笔记').last);
      await settleFrames(tester);
      expect(find.byType(AppGlassAlertDialog), findsOneWidget);
      expect(find.text('确定删除“${note.title}”吗？'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await capture(
        tester,
        key,
        mode == ThemeMode.light
            ? 'notes-delete-dialog-light'
            : 'notes-delete-dialog-dark',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('笔记详情工作台明暗截图', (tester) async {
    if (!_captureEnabled) return;
    await loadBetaReviewFonts(tester);
    setViewport(tester);
    final File frame = File('assets/icon/focubili_icon.png').absolute;
    final note = sampleNote(framePath: frame.path);
    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      final service = await noteServiceWith(note);
      final key = GlobalKey();
      await pumpWithImages(
        tester,
        host(
          key: key,
          mode: mode,
          home: VideoNoteDetailPage(note: note, noteService: service),
        ),
      );
      expect(find.text('笔记详情'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await capture(
        tester,
        key,
        mode == ThemeMode.light ? 'notes-detail-light' : 'notes-detail-dark',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('笔记分享海报纸页与经典长图明暗预览截图', (tester) async {
    if (!_captureEnabled) return;
    await loadBetaReviewFonts(tester);
    // 长图卡片高度随正文与截图自适应，放大视口避免居中 RenderFlex 溢出。
    setViewport(tester, size: const Size(460, 1500));
    final File frame = File('assets/icon/focubili_icon.png').absolute;
    final note = sampleNote(framePath: frame.path);
    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      final key = GlobalKey();
      await pumpWithImages(
        tester,
        host(
          key: key,
          mode: mode,
          home: Scaffold(
            body: Center(
              child: VideoNoteShareCard(
                note: note,
                style: VideoNoteShareStyle.paper,
              ),
            ),
          ),
        ),
      );
      expect(find.text('矩阵乘法就是线性空间的复合映射'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await capture(
        tester,
        key,
        mode == ThemeMode.light
            ? 'notes-share-paper-light'
            : 'notes-share-paper-dark',
      );

      await tester.pumpWidget(
        host(
          key: key,
          mode: mode,
          home: Scaffold(
            body: Center(
              child: VideoNoteShareCard(
                note: note,
                style: VideoNoteShareStyle.classic,
              ),
            ),
          ),
        ),
      );
      await settleFrames(tester);
      expect(tester.takeException(), isNull);
      await capture(
        tester,
        key,
        mode == ThemeMode.light
            ? 'notes-share-classic-light'
            : 'notes-share-classic-dark',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });
}
