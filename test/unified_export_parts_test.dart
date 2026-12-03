import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:focubili/models/player_overlay_data.dart';
import 'package:focubili/models/subscription.dart';
import 'package:focubili/models/video_note.dart';
import 'package:focubili/services/cached_player_overlay_service.dart';
import 'package:focubili/services/subscription_service.dart';
import 'package:focubili/services/video_note_export_service.dart';

VideoNote _note(String id) {
  final time = DateTime(2026, 7, 15, 19, 1);
  return VideoNote(
    id: id,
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
  );
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  group('SubtitleMemoryCache.exportCues', () {
    test('exports only identity-bearing, unexpired entries', () {
      final cache = SubtitleMemoryCache(capacityBytes: 64 * 1024);
      final now = DateTime(2026, 7, 15, 12);
      const cues = SubtitleCueLoadResult(
        status: SubtitleLoadStatus.available,
        message: '',
        cues: <SubtitleCue>[
          SubtitleCue(
            from: Duration.zero,
            to: Duration(seconds: 2),
            content: '你好',
          ),
        ],
      );
      cache.put('k1', cues, now, bvid: 'BV1', cid: 10, trackId: 't1');
      // 无身份条目不导出。
      cache.put('k2', cues, now);

      final exported = cache.exportCues(now);
      expect(exported, hasLength(1));
      expect(exported.single['bvid'], 'BV1');
      expect(exported.single['cid'], 10);
      expect(exported.single['trackId'], 't1');
      final list = exported.single['cues'] as List;
      expect(list, hasLength(1));
      expect((list.first as Map)['content'], '你好');

      // 过期后不再导出。
      expect(cache.exportCues(now.add(const Duration(minutes: 6))), isEmpty);
    });
  });

  group('VideoNoteExportService.addToUnifiedArchive', () {
    test('writes markdown and json, reporting missing frames', () async {
      final archive = Archive();
      const service = VideoNoteExportService();
      final missing = await service.addToUnifiedArchive(archive, <VideoNote>[
        _note('n1'),
      ]);
      expect(missing, 0); // 无截图时不计缺失
      final names = archive.files.map((f) => f.name).toList();
      expect(names, contains('notes/focubili_notes.md'));
      expect(names, contains('notes/focubili_notes.json'));
    });

    test('empty selection adds nothing', () async {
      final archive = Archive();
      const service = VideoNoteExportService();
      expect(await service.addToUnifiedArchive(archive, <VideoNote>[]), 0);
      expect(archive.files, isEmpty);
    });
  });

  group('SubscriptionService.exportLocalData', () {
    test('exports sources/feed without runtime fields', () async {
      final service = SubscriptionService();
      addTearDown(service.dispose);
      await service.initialize();
      final data = await service.exportLocalData();
      expect(data['format'], 'focubili.subscriptions');
      expect(data['version'], 1);
      expect(data.containsKey('leaseOwner'), isFalse);
      expect(data.containsKey('notificationClaims'), isFalse);
      expect(data['sources'], isA<List>());
      expect(data['feed'], isA<List>());
      expect(data['history'], isA<Map>());
    });
  });
}
