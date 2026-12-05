import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:focubili/features/profile/offline_videos_page.dart';
import 'package:focubili/models/offline_video_download.dart';
import 'package:focubili/models/video_preview.dart';
import 'package:focubili/services/offline_download_queue.dart';
import 'package:focubili/services/offline_video_service.dart';

/// 记录删除调用并返回固定列表的服务替身，不接触真实文件系统。
class _SelectionLibrary extends OfflineVideoService {
  _SelectionLibrary(this.records);

  List<OfflineVideoDownload> records;
  final List<String> deleted = <String>[];

  @override
  Future<List<OfflineVideoDownload>> loadDownloads() async =>
      List<OfflineVideoDownload>.of(records);

  @override
  Future<int> totalSizeBytes() async => records.fold<int>(
    0,
    (int sum, OfflineVideoDownload r) => sum + r.sizeBytes,
  );

  @override
  Future<bool> delete(String bvid, {int? cid}) async {
    deleted.add('$bvid:$cid');
    records = records.where((OfflineVideoDownload r) => r.cid != cid).toList();
    return true;
  }
}

/// 构造一条已缓存记录；不同 cid 即不同单卡。
OfflineVideoDownload _record(int cid) => OfflineVideoDownload(
  bvid: 'BV1GJ411x7h$cid',
  cid: cid,
  title: '视频 $cid',
  coverUrl: '',
  ownerName: 'UP',
  filePath: 'video-$cid.mp4',
  sizeBytes: 100,
  qualityId: 32,
  qualityLabel: '480P',
  duration: const Duration(minutes: 2),
  downloadedAt: DateTime(2026),
  status: OfflineDownloadStatus.ready,
  originalTitle: '视频 $cid',
);

/// 验证离线页的批量选择与批量删除。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  /// 构造页面并等待首帧完成；返回服务与队列供断言和显式关闭。
  Future<(OfflineDownloadQueue, _SelectionLibrary)> pumpPage(
    WidgetTester tester,
    List<OfflineVideoDownload> records,
  ) async {
    final service = _SelectionLibrary(records);
    final queue = OfflineDownloadQueue(library: service);
    await tester.pumpWidget(
      MaterialApp(
        home: OfflineVideosPage(
          offlineVideoService: service,
          downloadQueue: queue,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (queue, service);
  }

  testWidgets('批量选择入口出现且进入后显示复选框', (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final (queue, _) = await pumpPage(tester, <OfflineVideoDownload>[
      _record(1),
      _record(2),
    ]);

    final begin = find.byKey(const Key('begin-offline-selection'));
    expect(begin, findsOneWidget);
    await tester.tap(begin);
    await tester.pumpAndSettle();

    // 进入选择模式后出现复选框，且顶栏换成批量操作。
    expect(
      find.byKey(const Key('offline-select-BV1GJ411x7h1-1')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('delete-offline-selection')), findsOneWidget);
    expect(find.byKey(const Key('cancel-offline-selection')), findsOneWidget);
    expect(find.byKey(const Key('begin-offline-selection')), findsNothing);
    expect(tester.takeException(), isNull);
    await queue.close();
  });

  testWidgets('批量删除只删选中的条目', (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final (queue, service) = await pumpPage(tester, <OfflineVideoDownload>[
      _record(1),
      _record(2),
    ]);

    await tester.tap(find.byKey(const Key('begin-offline-selection')));
    await tester.pumpAndSettle();

    // 只勾第一条。
    await tester.tap(find.byKey(const Key('offline-select-BV1GJ411x7h1-1')));
    await tester.pumpAndSettle();
    expect(find.text('1 项已选'), findsOneWidget);

    await tester.tap(find.byKey(const Key('delete-offline-selection')));
    await tester.pumpAndSettle();
    // 确认对话框后再删。
    await tester.tap(find.byKey(const Key('confirm-delete-offline-selection')));
    await tester.pumpAndSettle();

    expect(service.deleted, <String>['BV1GJ411x7h1:1']);
    expect(find.byKey(const Key('offline-video-BV1GJ411x7h1-1')), findsNothing);
    expect(
      find.byKey(const Key('offline-video-BV1GJ411x7h2-2')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await queue.close();
  });

  testWidgets('取消选择会退出选择模式并清空已选', (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final (queue, _) = await pumpPage(tester, <OfflineVideoDownload>[
      _record(1),
      _record(2),
    ]);

    await tester.tap(find.byKey(const Key('begin-offline-selection')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('offline-select-BV1GJ411x7h1-1')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('cancel-offline-selection')));
    await tester.pumpAndSettle();

    // 回到普通模式：复选框消失，批量入口回来。
    expect(
      find.byKey(const Key('offline-select-BV1GJ411x7h1-1')),
      findsNothing,
    );
    expect(find.byKey(const Key('begin-offline-selection')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await queue.close();
  });
}
