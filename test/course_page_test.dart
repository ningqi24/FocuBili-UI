import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/features/classroom/course_page.dart';
import 'package:focubili/models/video_preview.dart';
import 'package:focubili/services/bilibili_course_service.dart';

import 'support/app_test_harness.dart';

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
      appTestApp(
        home: CoursePage(
          uri: Uri.parse('https://www.bilibili.com/cheese/play/ss42'),
          service: service,
          // 组件测试不初始化真实媒体后端。
          playerBuilder: (video) => Text('播放器 · ${video.bvid}'),
        ),
      ),
    );
    await tester.pump();
    expect(service.lookups, 1);
    expect(
      service.lastInput,
      Uri.parse('https://www.bilibili.com/cheese/play/ss42'),
    );
    // 加载成功后交给注入的播放器占位。
    await tester.pumpAndSettle();
    expect(find.textContaining('播放器 ·'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('failure shows a title plus retry and login actions', (
    tester,
  ) async {
    final service = _RecordingCourseService(
      error: const CourseLookupException('需要登录购买账号'),
    );
    await tester.pumpWidget(
      appTestApp(
        home: CoursePage(
          uri: Uri.parse('https://www.bilibili.com/cheese/play/ss42'),
          service: service,
          playerBuilder: (video) => Text('播放器 · ${video.bvid}'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('B站课堂'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);
    expect(find.text('登录购买账号'), findsOneWidget);
    // 首帧已完成一次加载。
    expect(service.lookups, 1);
    expect(tester.takeException(), isNull);
  });
}
