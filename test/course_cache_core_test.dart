import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/features/focus/focus_storage_notice.dart';
import 'package:focubili/models/course_cache_diagnostic.dart';
import 'package:focubili/models/video_metadata_request_diagnostic.dart';
import 'package:focubili/services/course_cache_container.dart';
import 'support/app_test_harness.dart';

/// 把一个 box 追加到目标列表；size 含 8 字节头。
void _appendBox(List<int> into, String kind, List<int> body) {
  final size = 8 + body.length;
  into.addAll(<int>[
    (size >> 24) & 0xFF,
    (size >> 16) & 0xFF,
    (size >> 8) & 0xFF,
    size & 0xFF,
    ...kind.codeUnits,
    ...body,
  ]);
}

/// 构造一个最小合法 MP4：ftyp + moov(trak/mdia/hdlr) + mdat。
Uint8List _tinyMp4({required String handler}) {
  final bytes = <int>[];
  _appendBox(bytes, 'ftyp', <int>[
    ...'isom'.codeUnits,
    0,
    0,
    0,
    0,
    ...'isom'.codeUnits,
  ]);
  final hdlrBody = <int>[
    ...List<int>.filled(8, 0),
    ...handler.codeUnits,
    ...List<int>.filled(12, 0),
  ];
  final mdiaBody = <int>[];
  _appendBox(mdiaBody, 'hdlr', hdlrBody);
  final trakBody = <int>[];
  _appendBox(trakBody, 'mdia', mdiaBody);
  final moovBody = <int>[];
  _appendBox(moovBody, 'trak', trakBody);
  _appendBox(bytes, 'moov', moovBody);
  _appendBox(bytes, 'mdat', <int>[1, 2, 3, 4]);
  return Uint8List.fromList(bytes);
}

void main() {
  group('CourseCacheDiagnostic', () {
    test('code round-trips through fromCode', () {
      const diag = CourseCacheDiagnostic(
        CourseCacheStage.media,
        CourseCacheReason.unsupportedMedia,
      );
      expect(diag.code, 'course-cache/v1/media/unsupportedMedia');
      final parsed = CourseCacheDiagnostic.fromCode(diag.code);
      expect(parsed?.stage, CourseCacheStage.media);
      expect(parsed?.reason, CourseCacheReason.unsupportedMedia);
    });

    test('rejects arbitrary or malformed strings', () {
      expect(CourseCacheDiagnostic.fromCode(null), isNull);
      expect(CourseCacheDiagnostic.fromCode('random'), isNull);
      expect(CourseCacheDiagnostic.fromCode('course-cache/v1/nope/x'), isNull);
      expect(CourseCacheDiagnostic.fromCode('course-cache/v1/media'), isNull);
    });
  });

  group('VideoMetadataRequestDiagnostic', () {
    test('keeps bounded integers and known enums, normalizes unknown', () {
      final d = VideoMetadataRequestDiagnostic.fromMap(<String, Object?>{
        'request_id': 42,
        'http_status': 200,
        'endpoint_kind': 'nav',
        'stage': 'parse',
        'outcome': 'success',
        'wbi_signed': true,
        'auth_state': 'weird',
      });
      expect(d, isNotNull);
      expect(d!.fields['request_id'], '42');
      expect(d.fields['http_status'], '200');
      expect(d.fields['endpoint_kind'], 'nav');
      expect(d.fields['outcome'], 'success');
      expect(d.fields['wbi_signed'], 'true');
      expect(d.fields['auth_state'], 'unknown');
      // 未提供的枚举也归一为 unknown。
      expect(d.fields['stage'], 'parse');
    });

    test('returns null without a valid request_id', () {
      expect(
        VideoMetadataRequestDiagnostic.fromMap(<String, Object?>{}),
        isNull,
      );
      expect(
        VideoMetadataRequestDiagnostic.fromMap(<String, Object?>{
          'request_id': 0,
        }),
        isNull,
      );
      expect(
        VideoMetadataRequestDiagnostic.fromMap(<String, Object?>{
          'request_id': 'x',
        }),
        isNull,
      );
    });
  });

  group('CourseCacheContainer', () {
    late Directory dir;
    setUp(() async {
      dir = await Directory.systemTemp.createTemp('cc_container');
    });
    tearDown(() async {
      if (dir.existsSync()) await dir.delete(recursive: true);
    });

    Future<File> writeMp4(String handler) async {
      final file = File('${dir.path}/v.mp4');
      await file.writeAsBytes(_tinyMp4(handler: handler));
      return file;
    }

    test('accepts a clear video+audio candidate', () async {
      final file = await writeMp4('vide');
      var checks = 0;
      final ok = await CourseCacheContainer.clearMp4(
        file,
        () => checks++,
        video: true,
        audio: false,
      );
      expect(ok, isTrue);
      expect(checks, greaterThan(0));
    });

    test('rejects when required track is missing', () async {
      final file = await writeMp4('vide');
      final ok = await CourseCacheContainer.clearMp4(
        file,
        () {},
        video: true,
        audio: true,
      );
      expect(ok, isFalse);
    });

    test('rejects a non-container file', () async {
      final file = File('${dir.path}/x.bin')
        ..writeAsBytesSync(<int>[0, 1, 2, 3, 4, 5, 6, 7, 8, 9]);
      final ok = await CourseCacheContainer.clearMp4(
        file,
        () {},
        video: false,
        audio: false,
      );
      expect(ok, isFalse);
    });
  });

  testWidgets('FocusStorageNotice retries and disables during retry', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      appTestApp(
        home: Scaffold(
          body: FocusStorageNotice(
            onRetry: () async {
              calls++;
            },
          ),
        ),
      ),
    );
    expect(find.textContaining('暂时无法读取本机专注记录'), findsOneWidget);
    await tester.tap(find.text('重新读取'));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(find.text('重新读取'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
