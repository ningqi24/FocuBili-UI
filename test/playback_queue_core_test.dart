import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/models/playback_queue.dart';
import 'package:focubili/services/app_update_transport.dart';

/// 验证播放队列的合并去重、分页前进检测与顺序保持。
void main() {
  PlaybackQueueItem item(String bvid, {int cid = 0}) =>
      PlaybackQueueItem(bvid: bvid, title: bvid);

  test('items are a read-only snapshot', () {
    final queue = PlaybackQueue(title: 't', items: [item('BV1'), item('BV2')]);
    final snapshot = queue.items;
    expect(snapshot.map((e) => e.bvid), ['BV1', 'BV2']);
    expect(() => snapshot.add(item('BV3')), throwsUnsupportedError);
  });

  test('loadMore merges new pages and dedupes by id', () async {
    var page = 0;
    final queue = PlaybackQueue(
      title: 't',
      items: [item('BV1')],
      hasMore: true,
      loadPage: (p) async {
        page = p;
        return PlaybackQueuePage([
          item('BV1'),
          item('BV2'),
          item('BV3'),
        ], hasMore: false);
      },
    );
    await queue.loadMore();
    expect(page, 1);
    expect(queue.items.map((e) => e.bvid), ['BV1', 'BV2', 'BV3']);
    expect(queue.hasMore, isFalse);
  });

  test(
    'loadMore surfaces a static error when a page does not advance',
    () async {
      final queue = PlaybackQueue(
        title: 't',
        items: [item('BV1')],
        hasMore: true,
        loadPage: (p) async => PlaybackQueuePage([item('BV1')], hasMore: true),
      );
      await queue.loadMore();
      // 第二页与首页完全重复且仍有 hasMore -> 视为没有前进。第一次可能成功，
      // 再次加载同一签名时抛错。
      await queue.loadMore();
      expect(queue.error, isNotNull);
    },
  );

  test('nextAfter returns the following item', () async {
    final queue = PlaybackQueue(title: 't', items: [item('BV1'), item('BV2')]);
    final next = await queue.nextAfter('BV1', 0);
    expect(next?.bvid, 'BV2');
    final none = await queue.nextAfter('BV2', 0);
    expect(none, isNull);
  });

  test('indexOf matches bvid and cid', () {
    final queue = PlaybackQueue(title: 't', items: [item('BV1'), item('BV2')]);
    expect(queue.indexOf('BV2', 0), 1);
    expect(queue.indexOf('BV9', 0), -1);
  });

  group('AppUpdateTransport validates sources', () {
    test('rejects non-https and unexpected hosts before any request', () async {
      final transport = AppUpdateTransport();
      await expectLater(
        transport.readJson(
          Uri.parse('http://api.github.com/repos/L1Xu4n/FocuBili/releases'),
        ),
        throwsFormatException,
      );
      await expectLater(
        transport.readJson(
          Uri.parse('https://evil.com/repos/L1Xu4n/FocuBili/releases'),
        ),
        throwsFormatException,
      );
      await expectLater(
        transport.readJson(
          Uri.parse('https://api.github.com/repos/x/y/releases'),
        ),
        throwsFormatException,
      );
    });

    test('rejects release asset from wrong host or path', () async {
      final transport = AppUpdateTransport();
      await expectLater(
        transport.readJson(
          Uri.parse(
            'https://api.github.com/repos/L1Xu4n/FocuBili/releases/download/x',
          ),
          releaseAsset: true,
        ),
        throwsFormatException,
      );
    });
  });
}
