import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/models/player_overlay_data.dart';
import 'package:focubili/services/subtitle_export_service.dart';

/// 注册字幕导出的时间戳格式、排序、过滤与文本/SRT 输出测试。
void main() {
  SubtitleCue cue(int fromMs, int toMs, String text) => SubtitleCue(
    from: Duration(milliseconds: fromMs),
    to: Duration(milliseconds: toMs),
    content: text,
  );

  test('时间戳格式：SRT 用逗号，文本用点', () {
    const time = Duration(hours: 1, minutes: 2, seconds: 3, milliseconds: 456);
    expect(formatSubtitleTimestamp(time, srt: true), '01:02:03,456');
    expect(formatSubtitleTimestamp(time), '01:02:03.456');
  });

  test('时间戳负数与超长会被夹紧', () {
    expect(
      formatSubtitleTimestamp(const Duration(seconds: -5)),
      '00:00:00.000',
    );
    expect(
      formatSubtitleTimestamp(const Duration(days: 5)),
      startsWith('48:00:00'),
    );
  });

  test('SRT 输出按开始时间排序并生成序号', () {
    const service = SubtitleExportService();
    final package = service.buildPackage(
      cues: [cue(2000, 3000, '第二条'), cue(0, 1000, '第一条')],
      format: SubtitleExportFormat.srt,
    );
    final text = utf8.decode(package.bytes);
    expect(package.cueCount, 2);
    expect(package.extension, 'srt');
    expect(text.indexOf('第一条') < text.indexOf('第二条'), isTrue);
    expect(text, contains('1\n00:00:00,000 --> 00:00:01,000'));
    expect(text, contains('2\n00:00:02,000 --> 00:00:03,000'));
  });

  test('文本格式带视频与字幕轨标题', () {
    const service = SubtitleExportService();
    final package = service.buildPackage(
      cues: [cue(0, 1000, '内容')],
      format: SubtitleExportFormat.text,
      videoLabel: '视频标题',
      trackLabel: '中文',
    );
    final text = utf8.decode(package.bytes);
    expect(package.extension, 'txt');
    expect(text, contains('视频标题'));
    expect(text, contains('字幕：中文'));
    expect(text, contains('[00:00:00.000 – 00:00:01.000]'));
  });

  test('过滤空文本与倒序时间，无有效条目时抛错', () {
    const service = SubtitleExportService();
    final package = service.buildPackage(
      cues: [cue(0, 1000, '   '), cue(2000, 1000, '倒序'), cue(3000, 4000, '有效')],
      format: SubtitleExportFormat.srt,
    );
    expect(package.cueCount, 1);
    expect(utf8.decode(package.bytes), contains('有效'));
    expect(
      () => service.buildPackage(
        cues: [cue(0, 1000, ' ')],
        format: SubtitleExportFormat.srt,
      ),
      throwsArgumentError,
    );
  });

  test('SRT 文本内的空行被压成单换行', () {
    const service = SubtitleExportService();
    final package = service.buildPackage(
      cues: [cue(0, 1000, '上\n\n下')],
      format: SubtitleExportFormat.srt,
    );
    final text = utf8.decode(package.bytes);
    expect(text, contains('上\n下'));
    expect(text.contains('上\n\n下'), isFalse);
  });
}
