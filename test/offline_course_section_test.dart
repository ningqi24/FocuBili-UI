import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:focubili/features/profile/offline_videos_page.dart';
import 'package:focubili/services/course_cache_access.dart';
import 'package:focubili/services/course_cache_library.dart';
import 'package:focubili/services/offline_download_queue.dart';

import 'offline_download_queue_test.dart' show QueueLibrary;

/// 不构造任何真实服务的课程访问替身：始终视为未登录，因此没有课程条目。
class _NoAccountAccess implements CourseCacheAccess {
  @override
  Future<int?> currentLocalMid() async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// 验证离线页课程区块：无课程时不干扰普通列表与空态。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  testWidgets('没有课程也没有下载时显示空态', (WidgetTester tester) async {
    final QueueLibrary downloads = QueueLibrary();
    final OfflineDownloadQueue queue = OfflineDownloadQueue(library: downloads);
    addTearDown(queue.close);
    final CourseCacheLibrary courses = CourseCacheLibrary(
      access: _NoAccountAccess(),
      root: () async => throw UnimplementedError('测试不读磁盘'),
    );
    addTearDown(courses.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: OfflineVideosPage(
          offlineVideoService: downloads,
          downloadQueue: queue,
          courseCacheLibrary: courses,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('offline-videos-empty')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
