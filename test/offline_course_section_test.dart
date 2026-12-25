import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:focubili/features/profile/offline_videos_page.dart';
import 'package:focubili/models/offline_video_download.dart';
import 'package:focubili/models/video_preview.dart';
import 'package:focubili/services/cache_lifecycle.dart';
import 'package:focubili/services/course_cache_library.dart';
import 'package:focubili/services/offline_download_queue.dart';
import 'package:focubili/services/offline_video_service.dart';
import 'support/app_test_harness.dart';

/// 返回固定记录的离线服务替身。
class _Library extends OfflineVideoService {
  _Library(this.records);

  final List<OfflineVideoDownload> records;

  @override
  Future<List<OfflineVideoDownload>> loadDownloads() async => records;

  @override
  Future<int> totalSizeBytes() async => 0;
}

OfflineVideoDownload _record(int cid) => OfflineVideoDownload(
  bvid: 'BV1GJ411x7h$cid',
  cid: cid,
  title: '离线视频 $cid',
  coverUrl: '',
  ownerName: 'UP',
  filePath: 'v-$cid.mp4',
  sizeBytes: 50,
  qualityId: 32,
  qualityLabel: '480P',
  duration: const Duration(minutes: 1),
  downloadedAt: DateTime(2026),
  status: OfflineDownloadStatus.ready,
  originalTitle: '离线视频 $cid',
  parts: <VideoPart>[
    VideoPart(
      pageNumber: 1,
      cid: cid,
      title: 'P1',
      duration: const Duration(minutes: 1),
    ),
  ],
);

/// 验证离线页课程区块：未登录时不应出现任何课程卡，也不应阻塞普通列表。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    // guest scope 让课程账号读取立即返回 null，不触网。
    CacheLifecycle.accountScope = 'guest';
  });

  testWidgets('未登录时不渲染课程卡，普通列表照常', (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final records = <OfflineVideoDownload>[_record(1), _record(2)];
    final service = _Library(records);
    final queue = OfflineDownloadQueue(library: service);

    await tester.pumpWidget(
      appTestApp(
        home: OfflineVideosPage(
          offlineVideoService: service,
          downloadQueue: queue,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 普通离线卡正常出现，课程卡一个都没有。
    expect(
      find.byKey(const Key('offline-video-BV1GJ411x7h1-1')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('offline-video-BV1GJ411x7h2-2')),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate((Widget w) {
        final key = w.key;
        return key is ValueKey<String> &&
            key.value.startsWith('offline-course-');
      }),
      findsNothing,
    );
    // 没有课程时两个列表都空才显示空态，这里不该是空态。
    expect(find.byKey(const Key('offline-videos-empty')), findsNothing);
    expect(tester.takeException(), isNull);

    await queue.close();
  });

  testWidgets('课程库为空时不会让页面停在加载中', (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final service = _Library(<OfflineVideoDownload>[]);
    final queue = OfflineDownloadQueue(library: service);
    final courses = CourseCacheLibrary();

    await tester.pumpWidget(
      appTestApp(
        home: OfflineVideosPage(
          offlineVideoService: service,
          downloadQueue: queue,
          courseCacheLibrary: courses,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 加载指示器必须消失，空态必须出现。
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byKey(const Key('offline-videos-empty')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await queue.close();
    courses.dispose();
  });
}
