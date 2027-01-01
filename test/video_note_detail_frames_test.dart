import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:focubili/features/notes/video_note_detail_page.dart';
import 'package:focubili/models/video_note.dart';
import 'package:focubili/services/video_note_service.dart';
import 'support/app_test_harness.dart';

/// 验证笔记详情页把多张截图按顺序展示，并保留原有的全屏浏览入口。
void main() {
  late Directory temp;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    temp = await Directory.systemTemp.createTemp('note_detail_frames');
  });

  tearDown(() async {
    if (temp.existsSync()) await temp.delete(recursive: true);
  });

  Future<String> makeImage(String name) async {
    // 1x1 PNG，保证 Image.file 能解码。
    const bytes = <int>[
      0x89,
      0x50,
      0x4E,
      0x47,
      0x0D,
      0x0A,
      0x1A,
      0x0A,
      0x00,
      0x00,
      0x00,
      0x0D,
      0x49,
      0x48,
      0x44,
      0x52,
      0x00,
      0x00,
      0x00,
      0x01,
      0x00,
      0x00,
      0x00,
      0x01,
      0x08,
      0x06,
      0x00,
      0x00,
      0x00,
      0x1F,
      0x15,
      0xC4,
      0x89,
      0x00,
      0x00,
      0x00,
      0x0A,
      0x49,
      0x44,
      0x41,
      0x54,
      0x78,
      0x9C,
      0x63,
      0x00,
      0x01,
      0x00,
      0x00,
      0x05,
      0x00,
      0x01,
      0x0D,
      0x0A,
      0x2D,
      0xB4,
      0x00,
      0x00,
      0x00,
      0x00,
      0x49,
      0x45,
      0x4E,
      0x44,
      0xAE,
      0x42,
      0x60,
      0x82,
    ];
    final file = File('${temp.path}/$name')..writeAsBytesSync(bytes);
    return file.path;
  }

  Future<VideoNote> makeNote(List<VideoNoteFrame> frames) async {
    final time = DateTime(2026, 7, 15, 19, 1);
    final note = VideoNote(
      id: 'n1',
      bvid: 'BV1GJ411x7h7',
      videoTitle: '视频',
      ownerName: 'UP',
      partCid: 1,
      partPageNumber: 1,
      partTitle: 'P1',
      title: '标题',
      body: '正文',
      createdAt: time,
      updatedAt: time,
      position: const Duration(seconds: 12),
      frames: frames,
    );
    final prefs = await SharedPreferences.getInstance();
    final service = VideoNoteService(preferencesLoader: () async => prefs);
    await service.saveNote(note);
    return note;
  }

  Future<VideoNoteService> service() async {
    final prefs = await SharedPreferences.getInstance();
    return VideoNoteService(preferencesLoader: () async => prefs);
  }

  Widget host(VideoNote note, VideoNoteService noteService) => appTestApp(
    home: VideoNoteDetailPage(note: note, noteService: noteService),
  );

  testWidgets('多张画面全部渲染并标注数量', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final a = await makeImage('a.png');
    final b = await makeImage('b.png');
    final note = await makeNote(<VideoNoteFrame>[
      VideoNoteFrame(path: a, position: const Duration(seconds: 5)),
      VideoNoteFrame(path: b, position: const Duration(seconds: 9)),
    ]);
    await tester.pumpWidget(host(note, await service()));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('note-detail-frame-section')), findsOneWidget);
    expect(find.textContaining('2 张'), findsOneWidget);
    final images = find.descendant(
      of: find.byKey(const Key('note-detail-frame-section')),
      matching: find.byType(Image),
    );
    expect(images, findsNWidgets(2));
    // 第一张仍保留原全屏入口 key。
    expect(find.byKey(const Key('open-note-frame-fullscreen')), findsOneWidget);
    expect(find.byKey(const ValueKey('note-frame-1')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('单张画面不显示数量后缀', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final a = await makeImage('a.png');
    final note = await makeNote(<VideoNoteFrame>[
      VideoNoteFrame(path: a, position: const Duration(seconds: 5)),
    ]);
    await tester.pumpWidget(host(note, await service()));
    await tester.pumpAndSettle();
    expect(find.text('视频截图'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
