import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/models/offline_download_task.dart';
import 'package:focubili/models/video_preview.dart';

/// 验证下载任务模型新增字段的向后兼容与拷贝语义。
void main() {
  VideoPreview video() => const VideoPreview(
    bvid: 'BV1xx411c7mD',
    cid: 10,
    title: '视频',
    ownerName: 'UP',
    parts: <VideoPart>[
      VideoPart(
        pageNumber: 1,
        cid: 10,
        title: 'P1',
        duration: Duration(minutes: 1),
      ),
    ],
  );

  test('legacy JSON without the new fields still parses', () {
    // 只包含重构前就存在的字段，模拟旧版本写入的队列。
    final legacy = <String, Object?>{
      'bvid': 'BV1xx411c7mD',
      'title': '视频',
      'ownerName': 'UP',
      'coverUrl': '',
      'cid': 10,
      'pageNumber': 1,
      'partTitle': 'P1',
      'durationMs': 60000,
      'quality': 64,
      'createdAt': DateTime(2026, 7, 15).toIso8601String(),
      'receivedBytes': 128,
      'totalBytes': 1024,
      'status': 'downloading',
      'bytesPerSecond': 2.5,
    };
    final task = OfflineDownloadTask.fromJson(
      jsonDecode(jsonEncode(legacy)) as Map<String, dynamic>,
    );
    expect(task.video.bvid, 'BV1xx411c7mD');
    expect(task.receivedBytes, 128);
    expect(task.status, DownloadTaskStatus.downloading);
    // 新字段回退到安全默认值。
    expect(task.courseMid, isNull);
    expect(task.cacheLocationId, isNull);
    expect(task.completedAt, isNull);
    expect(task.requireExactQuality, isFalse);
    expect(task.courseDiagnostic, isNull);
  });

  test(
    'copyWith keeps course identity and clears completion off-completed',
    () {
      final task = OfflineDownloadTask(
        video: video(),
        part: video().parts.first,
        quality: 64,
        createdAt: DateTime(2026, 7, 15),
        courseMid: 42,
        cacheLocationId: 'root-a',
        completedAt: DateTime(2026, 7, 15, 1),
        status: DownloadTaskStatus.completed,
      );
      final copied = task.copyWith(status: DownloadTaskStatus.downloading);
      expect(copied.courseMid, 42);
      expect(copied.cacheLocationId, 'root-a');
      // 回到未完成状态时清空完成时间。
      expect(copied.completedAt, isNull);
    },
  );

  test('round-trips the new fields through JSON', () {
    // requireExactQuality 只对普通投稿生效，课程任务恒为 false。
    final task = OfflineDownloadTask(
      video: video(),
      part: video().parts.first,
      quality: 80,
      createdAt: DateTime(2026, 7, 15),
      cacheLocationId: 'root-b',
      requireExactQuality: true,
    );
    final restored = OfflineDownloadTask.fromJson(
      jsonDecode(jsonEncode(task.toJson())) as Map<String, dynamic>,
    );
    expect(restored.courseMid, isNull);
    expect(restored.cacheLocationId, 'root-b');
    expect(restored.requireExactQuality, isTrue);
  });
}
