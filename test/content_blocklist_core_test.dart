import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:focubili/models/content_blocklist.dart';
import 'package:focubili/models/video_preview.dart';
import 'package:focubili/services/content_blocklist_service.dart';

/// 验证本地内容屏蔽规则的核心逻辑：规则校验、命中判定与持久化增删。
/// 这些是纯模型/服务测试，不依赖搜索页等界面实现。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  group('ContentBlockRule 校验', () {
    test('UID 规则只接受正整数并归一化', () {
      expect(
        const ContentBlockRule(
          ContentBlockKind.creatorUid,
          ' 123 ',
        ).validated().value,
        '123',
      );
      expect(
        () => const ContentBlockRule(
          ContentBlockKind.creatorUid,
          'abc',
        ).validated(),
        throwsArgumentError,
      );
      expect(
        () => const ContentBlockRule(
          ContentBlockKind.creatorUid,
          '0',
        ).validated(),
        throwsArgumentError,
      );
    });

    test('文本规则去除首尾空格、拒绝超长和控制字符', () {
      expect(
        const ContentBlockRule(
          ContentBlockKind.creatorName,
          '  某UP  ',
        ).validated().value,
        '某UP',
      );
      expect(
        () => ContentBlockRule(
          ContentBlockKind.videoTitleKeyword,
          'x' * 101,
        ).validated(),
        throwsArgumentError,
      );
      expect(
        () => const ContentBlockRule(
          ContentBlockKind.creatorName,
          'a\nb',
        ).validated(),
        throwsArgumentError,
      );
    });
  });

  group('ContentBlocklist 命中判定', () {
    const list = ContentBlocklist(
      videos: {'BV1xx411c7mD': '某视频'},
      creators: {42: '某UP'},
      rules: {
        ContentBlockKind.creatorName: ['黑名单UP'],
        ContentBlockKind.creatorKeyword: ['搬运'],
        ContentBlockKind.videoTitleKeyword: ['广告'],
        ContentBlockKind.videoTag: ['引战'],
      },
    );

    test('精确视频与稳定 UID 命中', () {
      expect(list.blocks(bvid: 'BV1xx411c7mD', ownerMid: 1), isTrue);
      expect(list.blocksCreator(uid: 42), isTrue);
      expect(list.blocks(bvid: 'BVother', ownerMid: 42), isTrue);
    });

    test('昵称精确 / 关键词 / 标题 / 标签', () {
      expect(list.blocksCreator(uid: 999, nickname: '黑名单UP'), isTrue);
      expect(
        list.blocksCreator(uid: 999, nickname: '我是黑名单UP呀'),
        isFalse,
      ); // 精确匹配
      expect(list.blocksCreator(uid: 999, nickname: '搬运工'), isTrue); // 关键词包含
      expect(list.blocks(bvid: 'BVx', ownerMid: 999, title: '这是广告'), isTrue);
      expect(
        list.blocks(bvid: 'BVx', ownerMid: 999, title: '正常', tags: ['引战']),
        isTrue,
      );
      expect(
        list.blocks(bvid: 'BVx', ownerMid: 999, title: '正常', tags: ['引战合集']),
        isFalse, // 标签精确匹配
      );
    });

    test('includes / includesPreview 转发同一判定', () {
      const result = VideoSearchResult(
        bvid: 'BVx',
        title: '广告视频',
        ownerName: '路人',
        ownerMid: 777,
        duration: Duration(minutes: 1),
        thumbnailUrl: '',
        publishedAt: null,
        playCount: 0,
        danmakuCount: 0,
        episodeCountText: '',
      );
      // includes() 的语义是“未被屏蔽、可以包含”，命中标题关键词时应返回 false。
      expect(list.includes(result), isFalse);
    });
  });

  group('ContentBlocklistService 持久化', () {
    test('屏蔽后 load 读回，取消后移除', () async {
      const service = ContentBlocklistService();
      await service.blockVideo('BV1xx411c7mD', '标题');
      await service.blockCreator(42, 'UP');
      var list = await service.load();
      expect(list.videos.containsKey('BV1xx411c7mD'), isTrue);
      expect(list.creators.containsKey(42), isTrue);

      await service.unblockVideo('BV1xx411c7mD');
      await service.unblockCreator(42);
      list = await service.load();
      expect(list.videos.containsKey('BV1xx411c7mD'), isFalse);
      expect(list.creators.containsKey(42), isFalse);
    });

    test('saveRule 保存并可通过 removeRule 删除', () async {
      const service = ContentBlocklistService();
      await service.saveRule(
        const ContentBlockRule(ContentBlockKind.videoTitleKeyword, '广告'),
      );
      var list = await service.load();
      expect(list.rules[ContentBlockKind.videoTitleKeyword], contains('广告'));

      await service.removeRule(
        const ContentBlockRule(ContentBlockKind.videoTitleKeyword, '广告'),
      );
      list = await service.load();
      expect(
        list.rules[ContentBlockKind.videoTitleKeyword] ?? const [],
        isEmpty,
      );
    });

    test('非法 bvid / mid 抛错', () async {
      const service = ContentBlocklistService();
      expect(() => service.blockVideo('not-a-bv', 'x'), throwsArgumentError);
      expect(() => service.blockCreator(0, 'x'), throwsArgumentError);
    });
  });
}
