import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/models/ab_repeat_range.dart';
import 'package:focubili/models/playback_line_preference.dart';
import 'package:focubili/models/playback_mode.dart';
import 'package:focubili/services/bilibili_course_link.dart';
import 'package:focubili/services/course_cache_validity.dart';
import 'package:focubili/services/playback_route_policy.dart';

void main() {
  group('AbRepeatRange', () {
    test('validate rejects zero-length and out-of-range', () {
      const r = AbRepeatRange(
        bvid: 'BV1',
        cid: 2,
        a: Duration(seconds: 5),
        b: Duration(seconds: 5),
      );
      expect(r.validate(const Duration(minutes: 1)), isNotNull);
      const ok = AbRepeatRange(
        bvid: 'BV1',
        cid: 2,
        a: Duration(seconds: 1),
        b: Duration(seconds: 3),
      );
      expect(ok.validate(const Duration(minutes: 1)), isNull);
      expect(ok.validate(Duration.zero), isNotNull);
      expect(ok.validate(const Duration(seconds: 2)), isNotNull);
    });

    test('contains and matches', () {
      const r = AbRepeatRange(
        bvid: 'BV1',
        cid: 2,
        a: Duration(seconds: 1),
        b: Duration(seconds: 3),
      );
      expect(r.contains(const Duration(seconds: 1)), isTrue);
      expect(r.contains(const Duration(seconds: 3)), isFalse);
      expect(r.matches('BV1', 2), isTrue);
      expect(r.matches('BV1', 3), isFalse);
    });

    test('parse accepts seconds, mm:ss and hh:mm:ss', () {
      expect(parseAbRepeatTime('90'), const Duration(seconds: 90));
      expect(parseAbRepeatTime('1:30'), const Duration(seconds: 90));
      expect(
        parseAbRepeatTime('1:02:03'),
        const Duration(hours: 1, minutes: 2, seconds: 3),
      );
      expect(parseAbRepeatTime('1:75'), isNull);
      expect(parseAbRepeatTime('abc'), isNull);
    });

    test('format round-trips common values', () {
      expect(formatAbRepeatTime(const Duration(seconds: 5)), '00:05');
      expect(
        formatAbRepeatTime(const Duration(minutes: 1, seconds: 2)),
        '01:02',
      );
      expect(
        formatAbRepeatTime(const Duration(hours: 1, minutes: 2, seconds: 3)),
        '1:02:03',
      );
    });
  });

  group('PlaybackMode / PlaybackLinePreference', () {
    test('fromName falls back safely', () {
      expect(PlaybackMode.fromName('single'), PlaybackMode.single);
      expect(PlaybackMode.fromName('nope'), PlaybackMode.order);
      expect(
        PlaybackLinePreference.fromName('backup'),
        PlaybackLinePreference.backup,
      );
      expect(
        PlaybackLinePreference.fromName(null),
        PlaybackLinePreference.smart,
      );
    });
  });

  group('PlaybackRoutePolicy', () {
    test('keeps all unique urls and drops duplicates', () {
      const a = 'https://upos-sz.bilivideo.com/a.m4s';
      const b = 'https://upos-sz.bilivideo.com/b.m4s';
      final out = PlaybackRoutePolicy.order([a, b, a]);
      expect(out.toSet(), {a, b});
      expect(out.length, 2);
    });

    test('backup preference rotates first to last', () {
      const a = 'https://x.bilivideo.com/a';
      const b = 'https://y.bilivideo.com/b';
      final out = PlaybackRoutePolicy.order(
        [a, b],
        preference: PlaybackLinePreference.backup,
        preferNonPcdn: false,
      );
      expect(out.first, b);
    });

    test('detects pcdn hosts and mirror paths', () {
      expect(
        PlaybackRoutePolicy.isPcdn('https://x.mcdn.bilivideo.com/a'),
        isTrue,
      );
      expect(PlaybackRoutePolicy.isPcdn('https://szbdyd.com/a'), isTrue);
      expect(
        PlaybackRoutePolicy.isPcdn('https://upos-sz.bilivideo.com/a'),
        isFalse,
      );
    });
  });

  group('BilibiliCourseLink', () {
    test('parses official cheese ss/ep links only', () {
      expect(
        BilibiliCourseLink.parse('https://www.bilibili.com/cheese/play/ss123'),
        Uri.parse('https://www.bilibili.com/cheese/play/ss123'),
      );
      expect(
        BilibiliCourseLink.parse('https://www.bilibili.com/cheese/play/ep8'),
        Uri.parse('https://www.bilibili.com/cheese/play/ep8'),
      );
      expect(
        BilibiliCourseLink.parse('https://evil.com/cheese/play/ss1'),
        isNull,
      );
      expect(
        BilibiliCourseLink.parse('https://www.bilibili.com/video/BV1xx'),
        isNull,
      );
    });

    test('storage key round-trips', () {
      expect(BilibiliCourseLink.isStorageKey('cheese:ss42'), isTrue);
      expect(BilibiliCourseLink.isStorageKey('cheese:ss0'), isFalse);
      expect(
        BilibiliCourseLink.fromStorageKey('cheese:ss42'),
        Uri.parse('https://www.bilibili.com/cheese/play/ss42'),
      );
    });

    test('extracts from share text', () {
      final uri = BilibiliCourseLink.fromInput(
        '【课程】快来看 https://www.bilibili.com/cheese/play/ss99 吧！',
      );
      expect(uri, Uri.parse('https://www.bilibili.com/cheese/play/ss99'));
    });
  });

  group('CourseCacheExpiryKind', () {
    final checked = DateTime(2026, 1, 1, 12);

    test('serverDeadline accepts future deadline only', () {
      expect(
        CourseCacheExpiryKind.serverDeadline.accepts(
          checked,
          checked.add(const Duration(days: 1)),
        ),
        isTrue,
      );
      expect(
        CourseCacheExpiryKind.serverDeadline.accepts(
          checked,
          checked.subtract(const Duration(days: 1)),
        ),
        isFalse,
      );
      expect(
        CourseCacheExpiryKind.serverDeadline.accepts(null, checked),
        isFalse,
      );
    });

    test('legacyReceipt only accepts within 24h window', () {
      expect(
        CourseCacheExpiryKind.legacyReceipt.accepts(
          checked,
          checked.add(const Duration(hours: 12)),
        ),
        isTrue,
      );
      expect(
        CourseCacheExpiryKind.legacyReceipt.accepts(
          checked,
          checked.add(const Duration(days: 3)),
        ),
        isFalse,
      );
    });

    test('explicitLongTerm requires no declared deadline', () {
      expect(
        CourseCacheExpiryKind.explicitLongTerm.accepts(checked, null),
        isTrue,
      );
      expect(
        CourseCacheExpiryKind.explicitLongTerm.accepts(checked, checked),
        isFalse,
      );
    });

    test('usableAt respects now relative to window', () {
      final until = checked.add(const Duration(days: 1));
      expect(
        CourseCacheExpiryKind.serverDeadline.usableAt(
          checked.add(const Duration(hours: 1)),
          checked,
          until,
        ),
        isTrue,
      );
      expect(
        CourseCacheExpiryKind.serverDeadline.usableAt(
          checked.add(const Duration(days: 2)),
          checked,
          until,
        ),
        isFalse,
      );
    });
  });
}
