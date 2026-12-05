import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:focubili/features/profile/offline_videos_page.dart';
import 'package:focubili/services/course_cache_library.dart';
import 'package:focubili/services/offline_download_queue.dart';

import 'offline_download_queue_test.dart' show QueueLibrary;

/// 验证离线页课程区块：无课程时不干扰普通列表与空态。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  /// 用临时目录建库，避免读写真实缓存；测试账号读取失败时按无账号处理。
  CourseCacheLibrary library() =>
      CourseCacheLibrary(root: () async => throw UnimplementedError('测试不读磁盘'));

  testWidgets('没有课程也没有下载时显示空态', (WidgetTester tester) async {
    final QueueLibrary downloads = QueueLibrary();
    final OfflineDownloadQueue queue = OfflineDownloadQueue(library: downloads);
    addTearDown(queue.close);

    await tester.pumpWidget(
      MaterialApp(
        home: OfflineVideosPage(
          offlineVideoService: downloads,
          downloadQueue: queue,
          courseCacheLibrary: library(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('offline-videos-empty')), findsOneWidget);
    // 没有课程条目时不应出现任何课程卡。
    expect(find.byType(ListTile), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
