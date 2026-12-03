import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/features/common/discovery_blocklist.dart';
import 'package:focubili/models/content_blocklist.dart';
import 'package:focubili/models/public_profile.dart';
import 'package:focubili/models/subscription.dart';

CreatorVideo _video({
  String bvid = 'BV1',
  String title = '标题',
  int ownerMid = 0,
  String ownerName = '',
  List<String> tags = const <String>[],
}) => CreatorVideo(
  bvid: bvid,
  title: title,
  coverUrl: '',
  duration: const Duration(minutes: 1),
  ownerMid: ownerMid,
  ownerName: ownerName,
  tags: tags,
);

void main() {
  group('blocksCreatorPost', () {
    test('blocks by known owner UID', () {
      final list = ContentBlocklist(creators: {42: 'UP'});
      expect(
        blocksCreatorPost(
          list,
          _video(ownerMid: 42),
          profileMid: 42,
          profileName: 'UP',
        ),
        isTrue,
      );
    });

    test('blocks by tag rule', () {
      final list = ContentBlocklist(
        rules: {
          ContentBlockKind.videoTag: ['广告'],
        },
      );
      expect(
        blocksCreatorPost(
          list,
          _video(tags: ['广告', '推广']),
          profileMid: 1,
          profileName: 'X',
        ),
        isTrue,
      );
    });

    test('falls back to profile UID when the row has no owner', () {
      final list = ContentBlocklist(creators: {7: '同名'});
      // 行内没有 ownerMid/ownerName，但同属当前 profile，应使用 profile 身份判定。
      expect(
        blocksCreatorPost(list, _video(), profileMid: 7, profileName: '同名'),
        isTrue,
      );
    });

    test('does not block unrelated clean post', () {
      const list = ContentBlocklist();
      expect(
        blocksCreatorPost(
          list,
          _video(ownerMid: 5, tags: ['学习']),
          profileMid: 5,
          profileName: 'UP',
        ),
        isFalse,
      );
    });
  });

  group('blocksSubscriptionUpdate', () {
    test('blocks when a single creator source is blocked', () {
      final list = ContentBlocklist(creators: {9: 'UP'});
      final item = SubscriptionFeedItem(
        bvid: 'BV9',
        title: 't',
        coverUrl: '',
        sources: const {'creator:9': 'UP'},
        discoveredAt: DateTime(2026),
      );
      expect(blocksSubscriptionUpdate(list, item), isTrue);
    });

    test('leaves unverified when creator sources conflict', () {
      final list = ContentBlocklist(creators: {9: 'UP'});
      final item = SubscriptionFeedItem(
        bvid: 'BV9',
        title: 't',
        coverUrl: '',
        sources: const {'creator:9': 'UP', 'creator:10': '另一个'},
        discoveredAt: DateTime(2026),
      );
      expect(blocksSubscriptionUpdate(list, item), isFalse);
    });
  });
}
