import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/services/bilibili_http_user_agent.dart';
import 'package:focubili/services/http_user_agent_preferences.dart';

/// 验证自定义 HTTP User-Agent 的校验与路由白名单（不依赖界面）。
void main() {
  group('HttpUserAgentInput.normalize', () {
    test('空值返回 null，正常 product/comment 保留', () {
      expect(HttpUserAgentInput.normalize(''), isNull);
      expect(HttpUserAgentInput.normalize('   '), isNull);
      expect(
        HttpUserAgentInput.normalize('FocuBili/1.9 (Linux)'),
        'FocuBili/1.9 (Linux)',
      );
    });

    test('超长、非 ASCII、控制字符被拒绝', () {
      expect(
        () => HttpUserAgentInput.normalize('x' * 600),
        throwsFormatException,
      );
      expect(() => HttpUserAgentInput.normalize('中文'), throwsFormatException);
      expect(() => HttpUserAgentInput.normalize('a\nb'), throwsFormatException);
      expect(() => HttpUserAgentInput.normalize('a\tb'), throwsFormatException);
    });

    test('非法 product 格式被拒绝', () {
      expect(
        () => HttpUserAgentInput.normalize('not a valid / /'),
        throwsFormatException,
      );
    });
  });

  group('BilibiliHttpUserAgent 路由白名单', () {
    test('元数据路由允许，其他不允许', () {
      expect(
        BilibiliHttpUserAgent.allowsMetadata(
          Uri.parse(
            'https://api.bilibili.com/x/web-interface/wbi/view?bvid=BV1',
          ),
        ),
        isTrue,
      );
      expect(
        BilibiliHttpUserAgent.allowsMetadata(
          Uri.parse('https://api.bilibili.com/x/other/endpoint'),
        ),
        isFalse,
      );
      // 非 https 不允许
      expect(
        BilibiliHttpUserAgent.allowsMetadata(
          Uri.parse('http://api.bilibili.com/x/web-interface/view'),
        ),
        isFalse,
      );
    });

    test('仅普通清晰度档位使用播放兼容头', () {
      expect(BilibiliHttpUserAgent.allowsPlaybackQuality(16), isTrue);
      expect(BilibiliHttpUserAgent.allowsPlaybackQuality(64), isTrue);
      expect(BilibiliHttpUserAgent.allowsPlaybackQuality(80), isFalse);
    });
  });

  group('HttpUserAgentPreferences 读写', () {
    test('使用注入的读写器持久化并归一化', () async {
      String? stored;
      final prefs = HttpUserAgentPreferences(
        readValue: () async => stored,
        writeValue: (String? v) async => stored = v,
      );
      expect(await prefs.load(), isNull);
      await prefs.save('  FocuBili/1.9  ');
      expect(stored, 'FocuBili/1.9');
      expect(await prefs.load(), 'FocuBili/1.9');
      await prefs.save('');
      expect(stored, isNull);
    });

    test('读取异常时 forRequest 返回 null 而不抛出', () async {
      final prefs = HttpUserAgentPreferences(
        readValue: () async => throw StateError('boom'),
      );
      expect(await prefs.forRequest(), isNull);
    });
  });
}
