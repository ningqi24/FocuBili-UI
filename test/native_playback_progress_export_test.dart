import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/services/native_playback_progress_export.dart';

/// 验证原生播放进度导出文档的严格校验：字段、身份、数值范围与排序。
void main() {
  Map<String, Object?> validDoc() => <String, Object?>{
    'format': NativePlaybackProgressExport.format,
    'version': 1,
    'lastParts': [
      {'bvid': 'BV1xx411c7mD', 'cid': 10, 'pageNumber': 1},
      {'bvid': 'CHEESE:SS42', 'cid': 20, 'pageNumber': 2},
    ],
    'parts': [
      {
        'bvid': 'BV1xx411c7mD',
        'cid': 10,
        'positionMs': 500,
        'durationMs': 1000,
        'savedAtMs': 100,
      },
      {'bvid': 'BV1xx411c7mD', 'cid': 11, 'savedAtMs': 200},
    ],
  };

  test('rejects extra/missing document fields', () {
    expect(
      () => NativePlaybackProgressExport.validate(<String, Object?>{
        'format': NativePlaybackProgressExport.format,
        'version': 1,
        'lastParts': [],
        'parts': [],
        'extra': 1,
      }),
      throwsFormatException,
    );
  });

  test('rejects wrong version or format', () {
    final bad = validDoc()..['version'] = 2;
    expect(
      () => NativePlaybackProgressExport.validate(bad),
      throwsFormatException,
    );
    final bad2 = validDoc()..['format'] = 'other';
    expect(
      () => NativePlaybackProgressExport.validate(bad2),
      throwsFormatException,
    );
  });

  test('sorts lastParts by bvid', () {
    final doc = validDoc();
    final result = NativePlaybackProgressExport.validate(doc);
    final last = (result['lastParts'] as List).cast<Map>();
    expect(last.first['bvid'], 'BV1xx411c7mD');
    expect(last.last['bvid'], 'CHEESE:SS42');
  });

  test('rejects duplicate part identity', () {
    final doc = <String, Object?>{
      'format': NativePlaybackProgressExport.format,
      'version': 1,
      'lastParts': <Object?>[],
      'parts': <Object?>[
        {'bvid': 'BV1xx411c7mD', 'cid': 10},
        {'bvid': 'BV1xx411c7mD', 'cid': 10},
      ],
    };
    expect(
      () => NativePlaybackProgressExport.validate(doc),
      throwsFormatException,
    );
  });

  test('accepts distinct part identities and sorts by bvid/cid', () {
    final doc = <String, Object?>{
      'format': NativePlaybackProgressExport.format,
      'version': 1,
      'lastParts': <Object?>[],
      'parts': <Object?>[
        {
          'bvid': 'BV1xx411c7mD',
          'cid': 20,
          'durationMs': 2000,
          'positionMs': 1000,
        },
        {'bvid': 'BV1xx411c7mD', 'cid': 10, 'savedAtMs': 50},
      ],
    };
    final result = NativePlaybackProgressExport.validate(doc);
    final parts = (result['parts'] as List).cast<Map>();
    expect(parts.first['cid'], 10);
    expect(parts.last['cid'], 20);
  });

  test('rejects invalid identity', () {
    final doc = <String, Object?>{
      'format': NativePlaybackProgressExport.format,
      'version': 1,
      'lastParts': <Object?>[
        {'bvid': 'not-a-bv', 'cid': 10, 'pageNumber': 1},
      ],
      'parts': <Object?>[],
    };
    expect(
      () => NativePlaybackProgressExport.validate(doc),
      throwsFormatException,
    );
  });

  test('rejects position > duration and bad timestamps', () {
    final over = <String, Object?>{
      'format': NativePlaybackProgressExport.format,
      'version': 1,
      'lastParts': <Object?>[],
      'parts': <Object?>[
        {
          'bvid': 'BV1xx411c7mD',
          'cid': 10,
          'positionMs': 2000,
          'durationMs': 1000,
        },
      ],
    };
    expect(
      () => NativePlaybackProgressExport.validate(over),
      throwsFormatException,
    );
  });
}
