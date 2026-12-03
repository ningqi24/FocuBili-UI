import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/features/common/following_group_avatar.dart';
import 'package:focubili/models/account_collection.dart';

/// 验证关注分组头像只接受 B 站 CDN 的公开头像地址，最多三个且去重。
void main() {
  FollowedCreator creator(int mid, String avatar) => FollowedCreator(
    mid: mid,
    name: 'UP$mid',
    avatarUrl: avatar,
    sign: '',
    officialDescription: '',
    followedAt: null,
  );

  test('只接受 hdslb/biliimg 的 https 地址并去重', () {
    final urls = followingGroupAvatarUrls(<FollowedCreator>[
      creator(1, 'https://i0.hdslb.com/a.jpg'),
      creator(2, 'https://i0.hdslb.com/a.jpg'),
      creator(3, 'https://i1.hdslb.com/b.jpg'),
      creator(4, 'https://evil.example.com/c.jpg'),
      creator(5, 'http://i2.hdslb.com/d.jpg'),
    ]);
    expect(urls, <String>[
      'https://i0.hdslb.com/a.jpg',
      'https://i1.hdslb.com/b.jpg',
      'https://i2.hdslb.com/d.jpg',
    ]);
  });

  test('最多返回三个地址', () {
    final urls = followingGroupAvatarUrls(<FollowedCreator>[
      for (var i = 0; i < 6; i++) creator(i, 'https://i$i.hdslb.com/$i.jpg'),
    ]);
    expect(urls, hasLength(3));
  });

  test('协议相对地址会补成 https，带查询或端口的地址被拒绝', () {
    final urls = followingGroupAvatarUrls(<FollowedCreator>[
      creator(1, '//i0.hdslb.com/x.jpg'),
      creator(2, 'https://i0.hdslb.com/y.jpg?sign=1'),
      creator(3, 'https://i0.hdslb.com:8443/z.jpg'),
    ]);
    expect(urls, <String>['https://i0.hdslb.com/x.jpg']);
  });
}
