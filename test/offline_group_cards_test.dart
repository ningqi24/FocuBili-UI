import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:focubili/features/profile/offline_videos_page.dart';
import 'package:focubili/models/offline_video_download.dart';
import 'package:focubili/models/video_preview.dart';
import 'package:focubili/services/offline_download_queue.dart';
import 'package:focubili/services/offline_video_service.dart';

/// 返回固定缓存记录的服务替身，不接触真实文件系统。
class _FixedLibrary extends OfflineVideoService {
  _FixedLibrary(this.records);

  final List<OfflineVideoDownload> records;

  @override
  Future<List<OfflineVideoDownload>> loadDownloads() async => records;

  @override
  Future<int> totalSizeBytes() async => records.fold<int>(
    0,
    (int sum, OfflineVideoDownload r) => sum + r.sizeBytes,
  );
}

/// 构造一条已缓存记录；同一 BV 多调用几次即形成分 P 组。
OfflineVideoDownload _record(int cid, {int bytes = 100}) =>
    OfflineVideoDownload(
      bvid: 'BV1GJ411x7h7',
      cid: cid,
      title: '合集视频',
      coverUrl: '',
      ownerName: 'UP',
      filePath: 'part-$cid.mp4',
      sizeBytes: bytes,
      qualityId: 32,
      qualityLabel: '480P',
      duration: const Duration(minutes: 2),
      downloadedAt: DateTime(2026),
      status: OfflineDownloadStatus.ready,
      originalTitle: '合集视频',
      parts: <VideoPart>[
        VideoPart(
          pageNumber: cid,
          cid: cid,
          title: '分P $cid',
          duration: const Duration(minutes: 2),
        ),
      ],
    );

/// 验证离线页把同一视频的多个分 P 折叠成一张分组卡。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  /// 构造页面并等待首次加载完成。
  Future<void> pumpPage(
    WidgetTester tester,
    List<OfflineVideoDownload> records,
  ) async {
    final queue = OfflineDownloadQueue(library: _FixedLibrary(records));
    addTearDown(queue.close);
    await tester.pumpWidget(
      MaterialApp(
        home: OfflineVideosPage(
          offlineVideoService: _FixedLibrary(records),
          downloadQueue: queue,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('同一视频的多个分P折叠为一张分组卡', (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await pumpPage(tester, <OfflineVideoDownload>[
      _record(1, bytes: 100),
      _record(2, bytes: 200),
      _record(3, bytes: 300),
    ]);

    // 先确认记录确实被加载出来了，再判断是否折叠。
    expect(find.byKey(const Key('offline-videos-list')), findsOneWidget);
    expect(
      find.byKey(const Key('offline-videos-empty')),
      findsNothing,
      reason: '记录应已加载，不该落到空态',
    );
    // 三张单卡合成一张分组卡。
    expect(find.byKey(const Key('offline-group-BV1GJ411x7h7')), findsOneWidget);
    expect(find.byKey(const Key('offline-video-BV1GJ411x7h7-1')), findsNothing);
    expect(find.textContaining('3 个分 P 已缓存'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('只有一个分P时不折叠，仍显示单条卡', (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await pumpPage(tester, <OfflineVideoDownload>[_record(7)]);

    expect(find.byKey(const Key('offline-group-BV1GJ411x7h7')), findsNothing);
    expect(
      find.byKey(const Key('offline-video-BV1GJ411x7h7-7')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('点开分组卡进入只含该组分P的页面', (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await pumpPage(tester, <OfflineVideoDownload>[
      _record(11, bytes: 100),
      _record(12, bytes: 200),
    ]);

    await tester.tap(find.byKey(const Key('offline-group-BV1GJ411x7h7')));
    await tester.pumpAndSettle();

    // 组页展示视频名做标题，且不再出现分组卡自身。
    expect(find.text('合集视频'), findsWidgets);
    expect(find.byKey(const Key('offline-group-BV1GJ411x7h7')), findsNothing);
    expect(
      find.byKey(const Key('offline-video-BV1GJ411x7h7-11')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('offline-video-BV1GJ411x7h7-12')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
