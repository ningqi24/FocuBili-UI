import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/features/player/widgets/player_subtitle_sheet.dart';
import 'package:focubili/models/player_overlay_data.dart';
import 'package:focubili/platform/app_platform.dart';
import 'package:focubili/services/local_export_service.dart';
import 'support/app_test_harness.dart';

/// 验证字幕面板的「导出时间轴」：只有提供条目加载能力时才出现，且不泄露失败细节。
void main() {
  final track = SubtitleTrack(
    id: 't1',
    label: '中文',
    language: 'zh',
    isLocked: false,
    documentId: 'doc',
  );

  SubtitleTrackLoadResult tracks() => SubtitleTrackLoadResult(
    status: SubtitleLoadStatus.available,
    message: '',
    tracks: <SubtitleTrack>[track],
  );

  SubtitleCueLoadResult cues(List<SubtitleCue> values) => SubtitleCueLoadResult(
    status: SubtitleLoadStatus.available,
    message: '',
    cues: values,
  );

  Widget host({
    Future<SubtitleCueLoadResult> Function(SubtitleTrack)? loadCues,
    LocalExportService exportService = const LocalExportService(),
  }) => appTestApp(
    home: Scaffold(
      body: PlayerSubtitleSheet(
        videoLabel: '视频',
        offValue: 'off',
        fontSize: 16,
        isCurrentVideo: () => true,
        initialResult: tracks(),
        reloadTracks: () async => tracks(),
        onPreviewFontSize: (_) {},
        onCommitFontSize: (size) async => size,
        loadCues: loadCues,
        exportService: exportService,
      ),
    ),
  );

  testWidgets('未提供 loadCues 时不显示导出按钮', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1080, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('export-subtitle-t1')), findsNothing);
  });

  testWidgets('提供 loadCues 时显示导出按钮并可导出 SRT', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1080, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    String? savedName;
    Uint8List? savedBytes;
    var loadCount = 0;
    await tester.pumpWidget(
      host(
        loadCues: (t) async {
          loadCount++;
          return cues(<SubtitleCue>[
            const SubtitleCue(
              from: Duration.zero,
              to: Duration(seconds: 1),
              content: '你好',
            ),
          ]);
        },
        exportService: LocalExportService(
          platform: AppPlatform.android,
          saveDialog: (request) async {
            savedName = request.fileName;
            savedBytes = request.bytes;
            return '/tmp/x.srt';
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    final button = find.byKey(const ValueKey('export-subtitle-t1'));
    expect(button, findsOneWidget);
    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.tap(find.text('导出 SRT'));
    await tester.pumpAndSettle();

    expect(loadCount, 1);
    expect(savedName, endsWith('.srt'));
    expect(savedBytes, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('字幕不可用时提示失败且不保存文件', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1080, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var saved = false;
    await tester.pumpWidget(
      host(
        loadCues: (t) async =>
            const SubtitleCueLoadResult.unavailable(message: '需要登录后才可读取字幕。'),
        exportService: LocalExportService(
          platform: AppPlatform.android,
          saveDialog: (request) async {
            saved = true;
            return '/tmp/x.srt';
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('export-subtitle-t1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('导出文本（含时间轴）'));
    await tester.pumpAndSettle();
    expect(saved, isFalse);
    expect(find.textContaining('需要登录'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
