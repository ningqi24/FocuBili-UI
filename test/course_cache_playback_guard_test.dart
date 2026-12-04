import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/services/course_cache_playback_guard.dart';

/// 验证私有课程缓存路径识别：通用播放不得打开私有媒体。
void main() {
  late Directory root;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('course_guard');
  });

  tearDown(() async {
    if (root.existsSync()) await root.delete(recursive: true);
  });

  Future<File> writeFile(String relative) async {
    final file = File('${root.path}/$relative');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(<int>[1, 2, 3]);
    return file;
  }

  test('detects the private_course_v1 segment', () async {
    final file = await writeFile('private_course_v1/lesson.mp4');
    expect(await CourseCachePlaybackGuard.isPrivateFile(file), isTrue);
  });

  test('treats ordinary cache paths as public', () async {
    final file = await writeFile('offline/lesson.mp4');
    expect(await CourseCachePlaybackGuard.isPrivateFile(file), isFalse);
  });

  test('matches the segment case-insensitively and with backslashes', () async {
    final file = await writeFile('PRIVATE_COURSE_V1/lesson.mp4');
    expect(await CourseCachePlaybackGuard.isPrivateFile(file), isTrue);
    // 反斜杠路径在规范化后同样识别。
    final joined = '${root.path}\\private_course_v1\\lesson.mp4';
    final file2 = File(joined);
    expect(await CourseCachePlaybackGuard.isPrivateFile(file2), isTrue);
  });
}
