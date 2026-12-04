import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/features/classroom/course_page.dart';
import 'package:focubili/models/video_preview.dart';
import 'package:focubili/services/bilibili_course_service.dart';

/// 只记录调用的替身服务，避免访问网络，也不触发真实播放器。
class _RecordingCourseService implements BilibiliCourseService {
  _RecordingCourseService({this.error});

  final Object? error;
  int lookups = 0;
  Uri? lastInput;

  @override
  Future<VideoPreview> lookup(Uri input) async {
    lookups++;
    lastInput = input;
    if (error != null) throw error!;
    return const VideoPreview(
      bvid: 'cheese:ss42',
      cid: 100,
      title: '课程第一课',
      ownerName: '讲师',
      parts: <VideoPart>[
        VideoPart(
          pageNumber: 1,
          cid: 100,
          title: '第一课',
          duration: Duration(minutes: 10),
          courseEpisodeId: 5,
          courseAid: 900,
        ),
      ],
      courseSeasonId: 42,
      requestedCourseEpisodeId: 5,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('resolves the cheese link through the course service', (
    tester,
  ) async {
    final service = _RecordingCourseService();
    await tester.pumpWidget(
      MaterialApp(
        home: CoursePage(
          uri: Uri.parse('https://www.bilibili.com/cheese/play/ss42'),
          service: service,
          // 组件测试不初始化真实媒体后端。
          playerBuilder: (video) => Text('播放器 · ${video.bvid}'),
        ),
      ),
    );
    // 首帧即发起一次查询，且传入原始链接。
    await tester.pump();
    expect(service.lookups, 1);
    expect(
      service.lastInput,
      Uri.parse('https://www.bilibili.com/cheese/play/ss42'),
    );
  });

  testWidgets('shows retry and login affordances when loading fails', (
    tester,
  ) async {
    final service = _RecordingCourseService(
      error: const CourseLookupException('需要登录购买账号'),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: CoursePage(
          uri: Uri.parse('https://www.bilibili.com/cheese/play/ss42'),
          service: service,
          // 组件测试不初始化真实媒体后端。
          playerBuilder: (video) => Text('播放器 · ${video.bvid}'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('B站课堂'), findsOneWidget);
    expect(find.textContaining('需要登录购买账号'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);
    expect(find.text('登录购买账号'), findsOneWidget);
    await tester.tap(find.text('重试'));
    // 让重试产生的 Future 完成，异常会进入 FutureBuilder 而不是测试框架。
    await tester.pumpAndSettle();
    expect(service.lookups, 2);
    expect(find.textContaining('需要登录购买账号'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
