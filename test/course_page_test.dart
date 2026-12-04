import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/features/classroom/course_page.dart';
import 'package:focubili/models/video_preview.dart';
import 'package:focubili/services/bilibili_course_service.dart';

/// 只返回固定课程或抛错的替身服务，避免访问网络。
class _FakeCourseService implements BilibiliCourseService {
  _FakeCourseService({this.video, this.error});

  final VideoPreview? video;
  final Object? error;
  int lookups = 0;

  @override
  Future<VideoPreview> lookup(Uri input) async {
    lookups++;
    if (error != null) throw error!;
    return video!;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

VideoPreview _course() => const VideoPreview(
  aid: 1,
  bvid: 'cheese:ss42',
  cid: 100,
  title: '课程第一课',
  ownerName: '讲师',
  ownerMid: 7,
  ownerAvatarUrl: '',
  description: '',
  duration: Duration(minutes: 10),
  thumbnailUrl: '',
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

void main() {
  testWidgets('loads the course and opens the player', (tester) async {
    final service = _FakeCourseService(video: _course());
    await tester.pumpWidget(
      MaterialApp(
        home: CoursePage(
          uri: Uri.parse('https://www.bilibili.com/cheese/play/ss42'),
          service: service,
        ),
      ),
    );
    await tester.pump();
    expect(service.lookups, 1);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows a retry affordance when loading fails', (tester) async {
    final service = _FakeCourseService(
      error: const CourseLookupException('需要登录购买账号'),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: CoursePage(
          uri: Uri.parse('https://www.bilibili.com/cheese/play/ss42'),
          service: service,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('B站课堂'), findsOneWidget);
    expect(find.textContaining('需要登录购买账号'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);
    expect(find.text('登录购买账号'), findsOneWidget);
    // 点重试会再次请求。
    await tester.tap(find.text('重试'));
    await tester.pump();
    expect(service.lookups, 2);
    expect(tester.takeException(), isNull);
  });
}
